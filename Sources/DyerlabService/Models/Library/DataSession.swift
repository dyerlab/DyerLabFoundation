//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataSession.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import PopulationGenetics
import PresentationZen

/// A connection to one data file: its datasets open in a service of their own, and everything done to them saved.
///
/// Each result is a small write to the working copy. The library file changes only when the connection publishes.
public actor DataSession {
    /// What holds the datasets and runs requests on them. Its ids are the file's.
    public nonisolated let service: AnalysisService
    /// The datasets, in the order they were made.
    public private(set) var datasets: [StoredDataset] = []
    /// Why some datasets couldn't be read or made again, by id.
    public private(set) var problems: [String: String] = [:]
    /// The library file.
    public private(set) var file: URL

    /// The most values one part of a saved result may have.
    static let resultLimit = 500_000

    /// The library the file is from.
    private let library: DataLibrary
    /// The copy that is read and written.
    private let copy: WorkingCopy
    /// The copy, open.
    private let store = ProjectStore()
    /// The library file's state when it was last read or published; `nil` if there is none yet.
    private var state: FileState?
    /// How many changes had been written when the file was last published.
    private var publishedChanges: Int
    /// Whether the connection is still open.
    private var isOpen = true

    /// Opens a working copy.
    ///
    /// - Parameters:
    ///   - library: The library it is from.
    ///   - copy: The working copy.
    ///   - file: The library file, which a new one doesn't have yet.
    ///   - state: The library file's state when it was copied, or `nil` for a new one.
    ///   - isRecovering: Whether to publish what is there without reading the datasets (default `false`).
    /// - Throws: A `PersistenceError` if the copy can't be read.
    init(library: DataLibrary, copy: WorkingCopy, file: URL, state: FileState?, isRecovering: Bool = false)
        async throws {
        self.library = library
        self.copy = copy
        self.file = file
        self.state = state
        service = AnalysisService()
        // A new or recovered file has changes to publish even if nothing more is written.
        publishedChanges = state == nil || isRecovering ? -1 : 0
        try await store.open(at: copy.file)
        do {
            if !isRecovering { try await readDatasets() }
        } catch {
            await store.close()
            throw error
        }
        if state != nil, !isRecovering { publishedChanges = try await store.changeCount() }
    }

    /// Opens every dataset in the file, noting those that can't be.
    private func readDatasets() async throws {
        let outline = try await StoredContents.outline(of: store)
        try await store.installRequests()
        let listed = Set(try await store.datasets().map(\.id))
        for var dataset in outline {
            do {
                let record: DatasetRecord
                if dataset.source == .recipe, let provenance = dataset.provenance {
                    record = try await service.remake(id: dataset.id, name: dataset.name, by: provenance)
                } else {
                    record = await service.restore(try await StoredContents.read(dataset, from: store), id: dataset.id,
                                                   name: dataset.name, provenance: dataset.provenance)
                }
                dataset.counts = record.profile.counts
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                problems[dataset.id] = error.localizedDescription
            }
            if !listed.contains(dataset.id) { try await store.addDataset(dataset) }
            datasets.append(dataset)
        }
    }

    /// The file's own identity, given to it the first time it is needed.
    ///
    /// - Returns: A UUID.
    /// - Throws: A `PersistenceError`.
    public func fileID() async throws -> String {
        if let id = try await store.metadata(forKey: ProjectStore.MetadataKey.fileID) { return id }
        let id = UUID().uuidString
        try await store.setMetadata(id, forKey: ProjectStore.MetadataKey.fileID)
        try noteOrigin()
        return id
    }

    /// What has been noted about the project, by key. See `ProjectStore.MetadataKey`.
    ///
    /// - Returns: Every pair in the file.
    /// - Throws: A `PersistenceError`.
    public func metadata() async throws -> [String: String] { try await store.metadata() }

    /// Changes what is noted about the project.
    ///
    /// - Parameter changes: The new value for each key; `nil` or nothing removes it. Other keys keep theirs.
    /// - Throws: A `PersistenceError`, also for removing the project's name. Nothing is changed when it throws.
    public func updateMetadata(_ changes: [String: String?]) async throws {
        try await store.updateMetadata(changes)
        try noteOrigin()
    }

    // MARK: - Saving

    /// Every request made of the file's datasets, oldest first, with its results.
    ///
    /// - Returns: The requests.
    /// - Throws: A `PersistenceError`.
    public func requests() async throws -> [StoredRequest] { try await store.requests() }

    /// Saves a dataset that a request made.
    ///
    /// - Parameter record: The dataset, as the service gave it.
    /// - Returns: Its entry in the file.
    /// - Throws: A `PersistenceError`.
    @discardableResult
    public func add(_ record: DatasetRecord) async throws -> StoredDataset {
        let (source, parts) = StoredContents.storage(for: record.content)
        let dataset = StoredDataset(id: record.id, name: record.name, kind: record.profile.kind,
                                    counts: record.profile.counts, source: source, provenance: record.provenance)
        try await store.addDataset(dataset, parts: parts)
        datasets.append(dataset)
        try noteOrigin()
        return dataset
    }

    /// Adds the facts in a CSV to a dataset, such as its populations' coordinates, and saves it.
    ///
    /// Datasets and results made from it earlier don't change.
    ///
    /// - Parameters:
    ///   - id: The dataset's id.
    ///   - path: The CSV's path. One column names populations, individuals, loci or nodes.
    /// - Returns: The dataset as it is now, and what was added.
    /// - Throws: A `RequestProblem` if the CSV can't be used, or a `PersistenceError`. The dataset is then unchanged.
    public func decorate(_ id: String, withFileAt path: String) async throws
        -> (record: DatasetRecord, report: ResultDocument) {
        guard let index = datasets.firstIndex(where: { $0.id == id }) else {
            throw RequestProblem("There is no dataset “\(id)” in this file.")
        }
        guard datasets[index].source != .recipe else {
            throw RequestProblem("This dataset is made again from another each time its file is opened. Decorate "
                                 + "that one.")
        }
        guard let content = try await service.dataset(id).content as? any Decoratable else {
            throw RequestProblem("Only genotypes and graphs can be decorated.")
        }
        let url = try FileAccess.unrestricted.file(at: path), data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1),
              let table = DecorationTable(csv: text) else {
            throw RequestProblem("\(url.lastPathComponent) isn’t a CSV with a header, at least two differently named "
                                 + "columns and a row.")
        }
        func decorate(_ dataset: some Decoratable) throws -> (any CapabilityDataset, ResultDocument) {
            try dataset.decorated(with: table)
        }
        var (decorated, report) = try decorate(content)
        report.request = "Decorated with \(url.lastPathComponent)"

        var dataset = datasets[index], parts: [StoredPart] = []
        dataset.counts = decorated.profile.counts
        if let genotypes = decorated as? ImportedDataset {
            try await store.writeGeneticData(matrix: genotypes.matrix, parentage: genotypes.parentage,
                                             strata: genotypes.strata)
            parts = genotypes.parts
        } else if let graph = decorated as? GraphSnapshot {
            (dataset.source, parts) = (.columns, graph.parts)
        }
        try await store.updateDataset(dataset, parts: parts)
        datasets[index] = dataset
        try noteOrigin()
        guard let record = await service.replace(decorated, in: id) else { throw CancellationError() }
        return (record, report)
    }

    /// Removes a dataset and the requests made of it. The file's first dataset can't be removed; delete the file.
    ///
    /// - Parameter id: The dataset's id.
    /// - Throws: A `RequestProblem` if it is the first, or another is made from it each time the file opens.
    public func remove(_ id: String) async throws {
        guard let index = datasets.firstIndex(where: { $0.id == id }), index > 0 else {
            throw RequestProblem("A file’s main dataset can’t be removed without the file.")
        }
        if let other = datasets.first(where: { $0.source == .recipe && $0.provenance?.dataset == id }) {
            throw RequestProblem("“\(other.name)” is made from this each time the file opens. Delete that first.")
        }
        guard [.columns, .recipe].contains(datasets[index].source) else {
            throw RequestProblem("This dataset belongs to the project it was imported with, so it can’t be "
                                 + "deleted alone.")
        }
        try await store.removeDataset(id)
        _ = try? await service.close(id)
        datasets.remove(at: index)
        problems[id] = nil
        try noteOrigin()
    }

    /// Saves a request and its results.
    ///
    /// - Parameter request: The request. Its largest tables and plots are shortened, with a note that says so.
    /// - Throws: A `PersistenceError`.
    public func append(_ request: StoredRequest) async throws {
        var request = request
        for index in request.cards.indices {
            if case .result(let result) = request.cards[index].content {
                request.cards[index].content = .result(result.limited(toValues: Self.resultLimit))
            }
        }
        try await store.appendRequest(request)
        try noteOrigin()
    }

    /// Removes one result, and its request if that leaves it with none. Datasets it made stay.
    ///
    /// - Parameters:
    ///   - id: The result's id.
    ///   - request: The id of its request.
    /// - Throws: A `PersistenceError` if the copy can't be written.
    public func removeResult(_ id: UUID, of request: UUID) async throws {
        try await store.removeResult(id, of: request)
        try noteOrigin()
    }

    /// Marks the working copy as worth recovering.
    private func noteOrigin() throws {
        let origin = WorkingCopy.Origin(fileName: file.lastPathComponent, state: state)
        if copy.origin != origin { try copy.setOrigin(origin) }
    }

    // MARK: - Publishing

    /// Puts everything saved so far in the library file, and stays connected.
    ///
    /// - Returns: What became of the changes.
    /// - Throws: A file error. The working copy still has everything.
    @discardableResult
    public func publish() async throws -> PublishOutcome {
        guard isOpen, try await store.changeCount() != publishedChanges else { return .unchanged }
        let folder = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                                 appropriateFor: library.folder, create: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let finished = folder.appendingPathComponent(file.lastPathComponent)
        let changes = try await store.changeCount()
        try await store.copy(copy.file, to: finished)
        var outcome = PublishOutcome.published
        if let replaced = try FileCoordination.replace(file, with: finished, expecting: state) {
            state = replaced
        } else {
            let day = Date.now.formatted(.iso8601.year().month().day())
            let other = library.freeURL(named: "\(file.deletingPathExtension().lastPathComponent) (conflict \(day))")
            state = try FileCoordination.replace(other, with: finished, expecting: nil)
            file = other
            outcome = .keptBoth(other)
        }
        publishedChanges = changes
        try noteOrigin()
        return outcome
    }

    /// Publishes, then disconnects and frees the datasets. Closing again does nothing.
    ///
    /// - Returns: What became of the changes.
    /// - Throws: A file error. The connection stays open, and the working copy still has everything.
    @discardableResult
    public func close() async throws -> PublishOutcome {
        guard isOpen else { return .unchanged }
        let outcome = try await publish()
        isOpen = false
        await store.close()
        copy.remove()
        return outcome
    }
}
