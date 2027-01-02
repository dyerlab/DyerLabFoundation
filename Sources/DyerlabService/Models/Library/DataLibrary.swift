//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataLibrary.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PopulationGenetics
import PresentationZen

/// A folder of data files, one for each set of data imported.
///
/// The folder can be one that iCloud syncs. iCloud pays no attention to whether a database is open, so nothing here
/// ever holds a library file open: connecting copies it to `workspace`, and ``DataSession/publish()`` puts the finished
/// file back in one step. On an APFS disk the copy takes no time or space.
public struct DataLibrary: Sendable {
    /// A data file's extension, which GeneticStudio's projects have too: both are `ProjectStore` files.
    public static let fileExtension = "gstudio"

    /// The folder of data files.
    public let folder: URL
    /// A folder that isn't synced, for the copies being worked on.
    public let workspace: URL

    /// Creates a library.
    ///
    /// - Parameters:
    ///   - folder: The folder of data files, which must exist.
    ///   - workspace: A folder that isn't synced, for the copies being worked on. It is made when needed.
    public init(folder: URL, workspace: URL) {
        self.folder = folder
        self.workspace = workspace
    }

    // MARK: - Listing

    /// The data files, by name. Those that iCloud hasn't downloaded are listed as they were last seen.
    ///
    /// - Returns: The files.
    /// - Throws: A file error if the folder can't be read.
    @concurrent
    public func files() async throws -> [LibraryFile] {
        let urls = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil,
                                                               options: .skipsHiddenFiles)
        let known = readIndex()
        var index: [String: IndexEntry] = [:]
        var files: [LibraryFile] = []
        for url in urls where url.pathExtension.lowercased() == Self.fileExtension {
            guard let state = FileState(of: url) else { continue }
            let entry = known[url.lastPathComponent]
            var file = LibraryFile(url: url, datasets: entry?.datasets ?? [], isDownloaded: state.isDownloaded)
            (file.fileID, file.parentID, file.metadata) = (entry?.fileID, entry?.parentID, entry?.metadata ?? [:])
            // An index written before metadata was kept in it has none, so the file is read again.
            if state.isDownloaded, entry?.state.matches(state) != true || entry?.metadata == nil {
                do {
                    let metadata: [String: String]
                    (file.datasets, metadata) = try await Self.outline(of: url)
                    file.fileID = metadata[ProjectStore.MetadataKey.fileID]
                    file.parentID = metadata[ProjectStore.MetadataKey.parentFileID]
                    file.metadata = metadata
                } catch {
                    file.datasets = []
                    file.problem = error.localizedDescription
                }
            }
            if file.problem == nil, state.isDownloaded || entry != nil {
                index[file.id] = IndexEntry(state: state.isDownloaded ? state : entry?.state ?? state,
                                            datasets: file.datasets, fileID: file.fileID, parentID: file.parentID,
                                            metadata: file.metadata)
            }
            files.append(file)
        }
        if index != known { writeIndex(index) }
        return files.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// What was known of a file when it was last read.
    private struct IndexEntry: Codable, Equatable {
        /// The file's size and dates then, which tell whether it has changed.
        var state: FileState
        /// The datasets in it.
        var datasets: [StoredDataset]
        /// The file's own identity, if it has one.
        var fileID: String?
        /// The identity of the file it was made from, if there is one.
        var parentID: String?
        /// What is noted about the project; `nil` in an index from before this was kept.
        var metadata: [String: String]?
    }

    /// Where the index is.
    private var indexURL: URL { workspace.appendingPathComponent("index.json") }

    /// What was known of each file, by name; nothing if there is no index or it can't be read.
    private func readIndex() -> [String: IndexEntry] {
        (try? Data(contentsOf: indexURL)).flatMap { try? JSONDecoder().decode([String: IndexEntry].self, from: $0) }
            ?? [:]
    }

    /// Keeps what is known of each file.
    private func writeIndex(_ index: [String: IndexEntry]) {
        // Only a shortcut: without it the files are read again.
        try? FileManager.default.createDirectory(at: workspace, withIntermediateDirectories: true)
        try? JSONEncoder().encode(index).write(to: indexURL, options: .atomic)
    }

    /// The datasets in a file, and what is noted about the project.
    private static func outline(of url: URL) async throws -> ([StoredDataset], [String: String]) {
        let store = ProjectStore()
        try await store.open(at: url, mode: .readOnly)
        do {
            let outline = (try await StoredContents.outline(of: store), try await store.metadata())
            await store.close()
            return outline
        } catch {
            await store.close()
            throw error
        }
    }

    // MARK: - Connecting

    /// Connects to a data file.
    ///
    /// - Parameter file: The file.
    /// - Returns: The connection, with every dataset ready.
    /// - Throws: A file error, or a `PersistenceError` if it isn't a data file this version can read.
    @concurrent
    public func connect(to file: URL) async throws -> DataSession {
        try Self.checkIsClosed(file)
        let copy = try newWorkingCopy()
        do {
            let state = try FileCoordination.copy(file, to: copy.file)
            try copy.setOrigin(.init(fileName: file.lastPathComponent, state: state))
            return try await DataSession(library: self, copy: copy, file: file, state: state)
        } catch {
            copy.remove()
            throw error
        }
    }

    /// Reads one dataset from a file, to compare another file's with. The file isn't changed.
    ///
    /// - Parameters:
    ///   - id: The dataset's id in the file.
    ///   - file: The file.
    /// - Returns: The dataset.
    /// - Throws: As ``connect(to:)``, or a `RequestProblem` if there is no such dataset.
    @concurrent
    public func dataset(_ id: String, in file: URL) async throws -> DatasetRecord {
        let session = try await connect(to: file)
        do {
            let record = try await session.service.dataset(id)
            try await session.close()
            return record
        } catch {
            _ = try? await session.close()
            throw error
        }
    }

    /// Refuses a database whose latest changes are still in a file beside it, because a copy would lack them.
    private static func checkIsClosed(_ file: URL) throws {
        for suffix in ["-wal", "-journal"] {
            if let state = FileState(of: URL(fileURLWithPath: file.path + suffix)), state.size > 0 {
                throw RequestProblem(parameter: "path", "\(file.lastPathComponent) is in use by another program. Close "
                                     + "it there first.")
            }
        }
    }

    /// Makes an empty folder to work in.
    ///
    /// - Returns: The working copy, held by this process.
    /// - Throws: A file error if the folder can't be made or locked.
    func newWorkingCopy() throws -> WorkingCopy {
        let folder = workspace.appendingPathComponent(UUID().uuidString, isDirectory: true)
        guard let copy = try WorkingCopy(folder: folder) else { throw CocoaError(.fileLocking) }
        return copy
    }

    /// A place in the library for a new file, numbered if the name is taken.
    ///
    /// - Parameter name: The name wanted, without an extension.
    /// - Returns: A file that doesn't exist.
    func freeURL(named name: String) -> URL {
        let safe = name.replacingOccurrences(of: ": ", with: ", ").replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: CharacterSet(charactersIn: ".").union(.whitespacesAndNewlines))
        let base = safe.isEmpty ? "Data" : String(safe.prefix(120))
        for number in 1... {
            let url = folder.appendingPathComponent(number == 1 ? base : "\(base) \(number)")
                .appendingPathExtension(Self.fileExtension)
            if FileState(of: url) == nil { return url }
        }
        preconditionFailure("The numbers don’t run out.")
    }

    // MARK: - Importing

    /// Works out what kind of data a file holds and makes a data file of it. The original isn't changed.
    ///
    /// - Parameters:
    ///   - path: The file's path.
    ///   - name: What to call the data (default the file's name).
    ///   - format: How to read a CSV (default automatically).
    ///   - columns: What a genotype CSV's columns are (default detected).
    /// - Returns: A connection to the new data file, and an account of what was read.
    /// - Throws: A `RequestProblem` if it can't be read. Nothing is added to the library when it throws.
    @concurrent
    public func importFile(at path: String, named name: String? = nil, format: TextFormat = .automatic,
                           columns: GenotypeColumns = GenotypeColumns()) async throws
        -> (session: DataSession, report: ResultDocument) {
        let source = try FileAccess.unrestricted.file(at: path)
        let name = name ?? source.deletingPathExtension().lastPathComponent
        let copy = try newWorkingCopy()
        do {
            var notes: [String] = []
            if DatasetLoader.projectExtensions.contains(source.pathExtension.lowercased()) {
                try Self.checkIsClosed(source)
                _ = try FileCoordination.copy(source, to: copy.file)
            } else {
                let loaded = try await DatasetLoader.load(source.path, access: .unrestricted, format: format,
                                                          columns: columns)
                notes = loaded.flatMap(\.notes)
                try await StoredContents.create(at: copy.file, named: name, from: loaded,
                                                metadata: ["source_file": source.lastPathComponent])
            }
            let session = try await DataSession(library: self, copy: copy, file: freeURL(named: name), state: nil)
            guard let first = await session.datasets.first else {
                throw RequestProblem(parameter: "path", "\(source.lastPathComponent) holds no data.")
            }
            let report = Self.report(on: await session.datasets, first: first, from: source, notes: notes)
            try await session.append(StoredRequest(dataset: first.id, prompt: "Import \(source.lastPathComponent)",
                                                   cards: [StoredCard(content: .result(report))]))
            _ = try await session.publish()
            return (session, report)
        } catch {
            copy.remove()
            throw error
        }
    }

    /// Moves a file to the Trash. It must not be connected.
    ///
    /// - Parameter file: The file.
    /// - Returns: Where it is in the Trash, if the system says.
    /// - Throws: A file error, also if there is no Trash there; nothing is ever deleted outright.
    @concurrent
    @discardableResult
    public func trash(_ file: URL) async throws -> URL? { try FileCoordination.trash(file) }

    // MARK: - Files made from others

    /// Whether a dataset made by a request belongs in a file of its own rather than with the one it was made from.
    ///
    /// Genotypes and graphs do. A table, such as a distance matrix, is a result, and stays with the request for it.
    ///
    /// - Parameter kind: The kind of dataset made.
    /// - Returns: `true` if it belongs in its own file.
    public static func needsOwnFile(_ kind: DatasetKind) -> Bool { kind != .table }

    /// Puts a dataset that a request made in a data file of its own, which names the file it came from.
    ///
    /// - Parameters:
    ///   - record: The dataset, as the parent's service gave it.
    ///   - parent: The connection it was made in.
    ///   - request: The request that made it, which begins the new file's thread. Its `dataset` is ignored.
    /// - Returns: The new file, which isn't connected, and the dataset's id in it.
    /// - Throws: A `PersistenceError` or file error. Nothing is added to the library when it throws.
    @concurrent
    public func makeFile(for record: DatasetRecord, from parent: DataSession, request: StoredRequest) async throws
        -> (file: LibraryFile, dataset: String) {
        let parentID = try await parent.fileID()
        var provenance = record.provenance, metadata = [ProjectStore.MetadataKey.parentFileID: parentID]
        // What must stay on this Mac still must when part of it, or a graph of it, is in another file.
        let inherited = try await parent.metadata()
        for key in [ProjectStore.MetadataKey.localOnly, ProjectStore.MetadataKey.species] {
            metadata[key] = inherited[key]
        }
        if let source = provenance?.dataset {
            provenance?.dataset = "\(parentID)/\(source)"
            if record.profile.kind == .graph, let loci = try await parent.service.dataset(source).profile.names[.loci] {
                metadata[ProjectStore.MetadataKey.graphLocusReferences] =
                    String(decoding: try JSONEncoder().encode(loci), as: UTF8.self)
            }
        }
        let url = freeURL(named: record.name), copy = try newWorkingCopy()
        do {
            try await StoredContents.create(
                at: copy.file, named: url.deletingPathExtension().lastPathComponent,
                from: [LoadedDataset(name: record.name, content: record.content)], metadata: metadata,
                provenance: provenance)
            let session = try await DataSession(library: self, copy: copy, file: url, state: nil)
            guard let made = await session.datasets.first else { throw CocoaError(.fileWriteUnknown) }
            var request = request
            request.id = UUID()
            request.dataset = made.id
            for index in request.cards.indices {
                request.cards[index].id = UUID()
                request.cards[index].madeDataset = nil
            }
            try await session.append(request)
            var file = LibraryFile(url: url, datasets: [made], isDownloaded: true)
            file.fileID = try await session.fileID()
            file.parentID = parentID
            file.metadata = try await session.metadata()
            try await session.close()
            file.url = await session.file
            return (file, made.id)
        } catch {
            copy.remove()
            throw error
        }
    }

    /// The result that says what an import brought in.
    private static func report(on datasets: [StoredDataset], first: StoredDataset, from source: URL,
                               notes: [String]) -> ResultDocument {
        let kinds = datasets.map { dataset in
            let counts = dataset.counts.filter { $0.key != .numericColumns && $0.key != .locatedNodes && $0.value > 0 }
                .sorted { $0.key.rawValue < $1.key.rawValue }
                .map { "\($0.value.reportText) \($0.key.title)" }.joined(separator: ", ")
            return "\(dataset.name): \(dataset.kind.rawValue)\(counts.isEmpty ? "" : " (\(counts))")."
        }
        var result = ResultDocument("Import", [.text(kinds.joined(separator: "\n"))],
                                    notes: notes.map { .result($0) })
        result.request = "Read \(source.lastPathComponent) as \(first.kind.rawValue)"
        return result
    }

    // MARK: - Recovering

    /// Publishes the copies left by an app that stopped before it could, and deletes those with nothing new.
    ///
    /// - Returns: What became of each one that held changes, by the library file's name.
    @concurrent
    public func recover() async -> [(name: String, outcome: Result<PublishOutcome, any Error>)] {
        let folders = (try? FileManager.default.contentsOfDirectory(at: workspace, includingPropertiesForKeys: nil))
            ?? []
        var recovered: [(name: String, outcome: Result<PublishOutcome, any Error>)] = []
        for folder in folders where UUID(uuidString: folder.lastPathComponent) != nil {
            guard let copy = try? WorkingCopy(folder: folder) else { continue }
            guard let origin = copy.origin else {
                // It was never finished, so the library file or the file being imported still has everything.
                copy.remove()
                continue
            }
            let file = self.folder.appendingPathComponent(origin.fileName)
            if let state = FileState(of: file), state.matches(origin.state),
               FileManager.default.contentsEqual(atPath: file.path, andPath: copy.file.path) {
                copy.remove()
                continue
            }
            do {
                let session = try await DataSession(library: self, copy: copy, file: file, state: origin.state,
                                                    isRecovering: true)
                recovered.append((origin.fileName, .success(try await session.close())))
            } catch {
                // The copy stays where it is: it may be the only one.
                recovered.append((origin.fileName, .failure(error)))
            }
        }
        return recovered
    }
}
