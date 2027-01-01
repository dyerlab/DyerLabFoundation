//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetLoader.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen

/// Reads datasets from files, without changing them.
public enum DatasetLoader {

    /// The file name extensions it reads.
    public static let extensions = projectExtensions + ["pgraph", "geojson", "csv"]
    /// The extensions of the files that are databases.
    static let projectExtensions = [DataLibrary.fileExtension, "graphs"]

    /// Reads every dataset in a file.
    ///
    /// - Parameters:
    ///   - path: The file's path.
    ///   - access: Which files may be read.
    ///   - format: How to read a CSV (default automatically).
    ///   - columns: What a genotype CSV's columns are, where their names don't say (default detected).
    /// - Returns: The datasets: a project can hold genotypes, a graph and matrices.
    /// - Throws: A `RequestProblem` if the file may not be opened or can't be read.
    @concurrent
    public static func load(_ path: String, access: FileAccess, format: TextFormat = .automatic,
                            columns: GenotypeColumns = GenotypeColumns()) async throws -> [LoadedDataset] {
        let url = try access.file(at: path)
        let name = url.deletingPathExtension().lastPathComponent
        do {
            switch url.pathExtension.lowercased() {
            case let type where projectExtensions.contains(type):
                return try await project(url, name: name, access: access)
            case "pgraph":
                return [LoadedDataset(name: name, content: GraphSnapshot(try Graph.importPGraph(contentsOf: url)))]
            case "geojson":
                return [LoadedDataset(name: name, content: GraphSnapshot(try Graph.importGeoJSON(contentsOf: url)))]
            case "csv": return [try table(url, name: name, format: format, columns: columns)]
            default:
                throw RequestProblem(parameter: "path", "Files of this type can’t be opened. These can: "
                                     + "\(extensions.map { ".\($0)" }.joined(separator: ", ")).")
            }
        } catch let problem as RequestProblem {
            throw problem
        } catch {
            throw RequestProblem(parameter: "path", "\(url.lastPathComponent) can’t be read: "
                                 + error.localizedDescription)
        }
    }

    // MARK: - Projects

    /// The datasets in a project file, unless it is marked to stay on this Mac and may not be opened.
    private static func project(_ url: URL, name: String, access: FileAccess) async throws -> [LoadedDataset] {
        // SQLite may write beside a file it opens, so read a copy. On APFS a copy takes no space.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let copy = folder.appendingPathComponent(url.lastPathComponent)
        try FileManager.default.copyItem(at: url, to: copy)

        let store = ProjectStore()
        try await store.open(at: copy, mode: .readOnly)
        let isLocalOnly = try? await store.metadata(forKey: ProjectStore.MetadataKey.localOnly) == "true"
        await store.close()
        guard access.opensLocalOnlyProjects || isLocalOnly != true else {
            throw RequestProblem(parameter: "path", "This project is marked to stay on this Mac, so it can’t be opened "
                                 + "here.")
        }

        // Its own service makes again the datasets that are kept as recipes.
        let service = AnalysisService()
        try await store.open(at: copy, mode: .readOnly)
        var loaded: [LoadedDataset] = []
        do {
            for dataset in try await StoredContents.outline(of: store) {
                do {
                    let record = if dataset.source == .recipe, let provenance = dataset.provenance {
                        try await service.remake(id: dataset.id, name: dataset.name, by: provenance)
                    } else {
                        await service.restore(try await StoredContents.read(dataset, from: store), id: dataset.id,
                                              name: dataset.name, provenance: dataset.provenance)
                    }
                    loaded.append(LoadedDataset(name: dataset.name, content: record.content))
                } catch let problem as RequestProblem {
                    if !loaded.isEmpty {
                        loaded[loaded.count - 1].notes.append("“\(dataset.name)” was left out: "
                                                              + problem.localizedDescription)
                    }
                }
            }
            await store.close()
        } catch {
            await store.close()
            throw error
        }
        guard !loaded.isEmpty else { throw RequestProblem(parameter: "path", "The project holds no data.") }
        return loaded
    }

    // MARK: - CSV

    /// The dataset in a text file: genotypes if it has them, or else a table.
    private static func table(_ url: URL, name: String, format: TextFormat, columns: GenotypeColumns) throws
        -> LoadedDataset {
        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw RequestProblem(parameter: "path", "The file isn’t text.")
        }
        var layout = columns.applied(to: try GenotypeTableLayout(csv: text))
        let isGenotypes = switch format {
        case .genotypes: true
        case .table: false
        case .automatic: !columns.isEmpty || looksLikeGenotypes(text, loci: layout.locusColumns)
        }
        guard isGenotypes else {
            guard let table = TableDataset(try DataTable(csvData: data).figureColumns) else {
                throw RequestProblem(parameter: "path", "The table has no columns, or two share a name.")
            }
            return LoadedDataset(name: name, content: table)
        }
        if columns.isEmpty {
            // Such as an elevation after the coordinates, which the header alone can't tell from a locus.
            let facts = leadingFacts(in: text, before: layout.locusColumns)
            layout.locusColumns.removeFirst(facts.count)
            layout.unassignedColumns += facts
        }
        guard !layout.locusColumns.isEmpty else {
            throw RequestProblem(parameter: "locus_columns", "No locus columns were found after the last column of "
                                 + "metadata. Name them.")
        }
        var notes = ["Loci: \(layout.locusColumns.joined(separator: ", ")).",
                     layout.partitionColumns.isEmpty ? "No population column was found."
                         : "Strata, outermost first: \(layout.partitionColumns.joined(separator: ", "))."]
        var genotypes = try layout.importTable(csv: text)
        let kept = keepFacts(in: layout, of: text, for: &genotypes)
        if !kept.isEmpty { notes.append("Kept as facts about the populations: \(kept.joined(separator: ", ")).") }
        let ignored = layout.unassignedColumns.filter { !kept.contains($0) }
        if !ignored.isEmpty { notes.append("Ignored columns: \(ignored.joined(separator: ", ")).") }
        return LoadedDataset(name: name, content: genotypes, notes: notes)
    }

    /// Keeps the columns with no other role that say the same for everyone in a population, such as its elevation.
    ///
    /// - Returns: The columns kept.
    private static func keepFacts(in layout: GenotypeTableLayout, of text: String,
                                  for genotypes: inout ImportedDataset) -> [String] {
        guard let population = layout.partitionColumns.last, !layout.unassignedColumns.isEmpty,
              let table = DecorationTable(csv: text),
              let key = table.header.firstIndex(of: population) else { return [] }
        var kept: [String] = []
        for column in layout.unassignedColumns {
            guard let position = table.header.firstIndex(of: column),
                  let pair = DecorationTable(header: [population, column],
                                             rows: table.rows.map { [$0[key], $0[position]] }),
                  let match = pair.match([DecorationSubject("populations", names: Set(
                    genotypes.strata.values.compactMap(\.last?.name)).sorted(), headings: ["population"])]),
                  match.columns == [column], let values = match.values(column) else { continue }
            genotypes.setAttribute(column, to: values)
            kept.append(column)
        }
        return kept
    }

    /// The first columns taken for loci that have values but no pairs such as `120:124`, when later columns have them.
    private static func leadingFacts(in text: String, before loci: [String]) -> [String] {
        let cells = firstCells(of: text, in: loci)
        let facts = loci.prefix { name in
            let values = cells[name] ?? []
            return !values.isEmpty && !values.contains { $0.contains(":") }
        }
        return cells.values.contains { $0.contains { $0.contains(":") } } ? Array(facts) : []
    }

    /// The filled cells of some columns in the first rows.
    private static func firstCells(of text: String, in columns: [String]) -> [String: [String]] {
        let rows = csvToMatrix(raw: text.split(whereSeparator: \.isNewline).prefix(21).joined(separator: "\n"))
        guard let header = rows.first?.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }) else { return [:] }
        let wanted = Set(columns)
        var cells: [String: [String]] = [:]
        for (position, name) in header.enumerated() where wanted.contains(name) {
            cells[name] = rows.dropFirst().filter { position < $0.count }.map { $0[position] }
                .filter { !$0.isEmpty && $0 != "NA" }
        }
        return cells
    }

    /// Whether most of the filled locus cells in the first rows are pairs such as `120:124`.
    private static func looksLikeGenotypes(_ text: String, loci: [String]) -> Bool {
        let cells = firstCells(of: text, in: loci).values.joined()
        return !cells.isEmpty && cells.count { $0.contains(":") } * 2 > cells.count
    }
}
