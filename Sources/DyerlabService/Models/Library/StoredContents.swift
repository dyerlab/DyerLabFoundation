//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StoredContents.swift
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

/// Moves datasets' contents into and out of a data file.
enum StoredContents {

    /// The most values a table may have to be stored whole. A larger one is computed again.
    static let valueLimit = 1_000_000

    // MARK: - Listing

    /// The datasets in a file. One made by another program lists none, so they are worked out from its contents.
    ///
    /// - Parameter store: The open file.
    /// - Returns: The datasets.
    /// - Throws: A `PersistenceError`.
    static func outline(of store: ProjectStore) async throws -> [StoredDataset] {
        let present = await store.presentComponents
        if present.contains(.requests) {
            let datasets = try await store.datasets()
            if !datasets.isEmpty { return datasets }
        }
        let summary = try await store.readSummary()
        var datasets: [StoredDataset] = []
        func add(_ name: String, _ kind: DatasetKind, _ counts: [DatasetFact: Int], _ source: StoredDataset.Source) {
            datasets.append(StoredDataset(id: "d\(datasets.count + 1)", name: name, kind: kind, counts: counts,
                                          source: source, createdAt: summary.createdAt))
        }
        if let individuals = summary.individualCount, individuals > 0 {
            add(summary.projectName, .genotypes, [.individuals: individuals, .loci: summary.locusCount ?? 0],
                .genotypes)
        }
        if summary.hasGraph == true { add("\(summary.projectName) graph", .graph, [:], .graph) }
        if present.contains(.matrices) {
            var names: Set<String> = []
            for matrix in try await store.matrices() where names.insert(matrix.name).inserted {
                add(matrix.name, .table, [:], .matrix)
            }
        }
        return datasets
    }

    // MARK: - Reading

    /// Reads a dataset's contents.
    ///
    /// - Parameters:
    ///   - dataset: The dataset, which must not be a recipe.
    ///   - store: The open file.
    /// - Returns: The contents.
    /// - Throws: A `PersistenceError` or `RequestProblem` if they can't be read.
    static func read(_ dataset: StoredDataset, from store: ProjectStore) async throws -> any CapabilityDataset {
        switch dataset.source {
        case .genotypes:
            var genotypes = try await store.readDataset()
            // A file made by another program has no parts.
            if await store.presentComponents.contains(.requests) {
                genotypes.populationColumns = try await store.datasetParts(of: dataset.id)
                    .first { $0.name == "populations" }?.columns ?? []
            }
            return genotypes
        case .graph: return GraphSnapshot(try await store.readGraph().makeGraphWithAttributes())
        case .matrix:
            guard let data = try await store.matrixData(named: dataset.name),
                  let table = TableDataset(try JSONDecoder().decode(Matrix.self, from: data)) else { break }
            return table
        case .columns:
            let parts = try await store.datasetParts(of: dataset.id)
            if dataset.kind == .graph, let graph = GraphSnapshot(parts: parts) { return graph }
            if dataset.kind == .table, let columns = parts.first?.columns, let table = TableDataset(columns) {
                return table
            }
        default: break
        }
        throw RequestProblem("“\(dataset.name)” can’t be read by this version.")
    }

    // MARK: - Writing

    /// How a dataset made by a request is stored: whole, unless a request can cheaply make it again.
    ///
    /// Filtered genotypes are nearly as large as the originals and quick to filter again. A graph is small and can
    /// take minutes to estimate.
    ///
    /// - Parameter content: The contents.
    /// - Returns: Where the data goes, and its columns if they are stored.
    static func storage(for content: any CapabilityDataset) -> (source: StoredDataset.Source, parts: [StoredPart]) {
        if let graph = content as? GraphSnapshot { return (.columns, graph.parts) }
        if let table = content as? TableDataset, table.rowCount * table.columns.count <= valueLimit {
            return (.columns, [StoredPart(name: "columns", columns: table.columns)])
        }
        return (.recipe, [])
    }

    /// Makes a data file of newly read data.
    ///
    /// - Parameters:
    ///   - url: Where the file goes.
    ///   - name: The data's name.
    ///   - loaded: The data.
    ///   - metadata: Facts to keep about the project.
    ///   - provenance: The request that made the first dataset (default `nil`, it was imported).
    /// - Throws: A `PersistenceError`, or a `RequestProblem` for data that can't be stored.
    static func create(at url: URL, named name: String, from loaded: [LoadedDataset],
                       metadata: [String: String], provenance: Provenance? = nil) async throws {
        let store = ProjectStore()
        let metadata = metadata.merging([ProjectStore.MetadataKey.fileID: UUID().uuidString]) { given, _ in given }
        try await store.create(at: url, projectName: name, metadata: metadata)
        do {
            for (index, dataset) in loaded.enumerated() {
                var parts: [StoredPart] = [], source = StoredDataset.Source.genotypes
                if let genotypes = dataset.content as? ImportedDataset {
                    try await store.writeGeneticData(matrix: genotypes.matrix, parentage: genotypes.parentage,
                                                     strata: genotypes.strata)
                    parts = genotypes.parts
                } else if let graph = dataset.content as? GraphSnapshot {
                    (source, parts) = (.columns, graph.parts)
                } else if let table = dataset.content as? TableDataset {
                    (source, parts) = (.columns, [StoredPart(name: "columns", columns: table.columns)])
                } else {
                    throw RequestProblem("This kind of data can’t be stored.")
                }
                let profile = dataset.content.profile
                try await store.addDataset(
                    StoredDataset(id: "d\(index + 1)", name: index == 0 ? name : dataset.name, kind: profile.kind,
                                  counts: profile.counts, source: source,
                                  provenance: index == 0 ? provenance : nil), parts: parts)
            }
            await store.close()
        } catch {
            await store.close()
            throw error
        }
    }
}
