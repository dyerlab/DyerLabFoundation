//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisService.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import PresentationZen

/// Holds datasets and carries out requests on them: the one way in for apps, language models and the MCP server.
///
/// Every request goes through the same steps, whoever makes it: find the dataset, check that the capability can use
/// it, settle the options against the capability's description, run it away from the caller, and return a result that
/// says what was run. Datasets never change; a request that alters one makes another.
///
/// ```swift
/// let service = AnalysisService()
/// let data = try await service.open(example: .arapat)
/// let reply = try await service.run("genetic_diversity", on: data.id, options: ["statistics": .string("He")])
/// print(reply.result.markdown())
/// ```
public actor AnalysisService {
    /// What it can do.
    public nonisolated let catalog: CapabilityCatalog
    /// Which files it may read.
    public nonisolated let access: FileAccess
    /// The most results kept for reading again.
    public static let resultLimit = 200

    /// The open datasets, in the order they were opened.
    private var records: [DatasetRecord] = []
    /// The results given, in order.
    private var replies: [ServiceReply] = []
    /// The highest number given to a dataset.
    private var datasetCount = 0
    /// The number of results given.
    private var resultCount = 0

    /// Creates a service with no datasets.
    ///
    /// - Parameters:
    ///   - catalog: What it can do (default everything).
    ///   - access: Which files it may read (default any).
    public init(catalog: CapabilityCatalog = .standard, access: FileAccess = .unrestricted) {
        self.catalog = catalog
        self.access = access
    }

    // MARK: - Datasets

    /// The open datasets, oldest first.
    public var datasets: [DatasetRecord] { records }

    /// Finds an open dataset.
    ///
    /// - Parameter reference: Its id, or its name if only one has it.
    /// - Returns: The dataset.
    /// - Throws: A `RequestProblem` listing the open datasets if there is no match.
    public func dataset(_ reference: String) throws -> DatasetRecord {
        if let record = records.first(where: { $0.id == reference }) { return record }
        let named = records.filter { $0.name == reference }
        if named.count == 1 { return named[0] }
        let list = records.map { "\($0.id) (\($0.name), \($0.profile.kind.rawValue))" }.joined(separator: ", ")
        throw RequestProblem(parameter: "dataset", "There is no open dataset “\(reference)”. "
                             + (list.isEmpty ? "None is open yet." : "These are open: \(list)."))
    }

    /// Adds a dataset an app already has.
    ///
    /// - Parameters:
    ///   - content: Its data.
    ///   - name: Its name.
    /// - Returns: The open dataset.
    @discardableResult
    public func add(_ content: any CapabilityDataset, name: String) -> DatasetRecord {
        add(content, name: name, provenance: nil)
    }

    /// Opens every dataset in a file. The file isn't changed.
    ///
    /// - Parameters:
    ///   - path: The file's path.
    ///   - format: How to read a CSV (default automatically).
    ///   - columns: What a genotype CSV's columns are (default detected).
    /// - Returns: The open datasets, and how the file was read.
    /// - Throws: A `RequestProblem` if the file may not be opened or can't be read.
    public func open(_ path: String, format: TextFormat = .automatic, columns: GenotypeColumns = GenotypeColumns())
        async throws -> (datasets: [DatasetRecord], notes: [String]) {
        let loaded = try await DatasetLoader.load(path, access: access, format: format, columns: columns)
        return (loaded.map { add($0.content, name: $0.name) }, loaded.flatMap(\.notes))
    }

    /// The files that can be opened from the folders the service was given.
    ///
    /// - Parameter limit: The most to list (default 200).
    /// - Returns: Their paths, and whether that is all of them.
    public nonisolated func files(limit: Int = 200) -> (paths: [String], isComplete: Bool) {
        access.files(limit: limit)
    }

    /// Opens an example.
    ///
    /// - Parameter example: The example.
    /// - Returns: The open dataset.
    /// - Throws: An import error if its bundled file is missing.
    public func open(example: ExampleSource) throws -> DatasetRecord {
        let loaded = try example.load()
        return add(loaded.content, name: loaded.name)
    }

    /// Closes a dataset, forgetting its data. Datasets made from it stay open.
    ///
    /// - Parameter reference: Its id or name.
    /// - Returns: The dataset closed.
    /// - Throws: A `RequestProblem` if there is no match.
    @discardableResult
    public func close(_ reference: String) throws -> DatasetRecord {
        let record = try dataset(reference)
        records.removeAll { $0.id == record.id }
        return record
    }

    /// Opens a dataset under the next id.
    private func add(_ content: any CapabilityDataset, name: String, provenance: Provenance?) -> DatasetRecord {
        restore(content, id: "d\(datasetCount + 1)", name: name, provenance: provenance)
    }

    /// Opens a dataset under the id it had before. Later ones are numbered after it.
    ///
    /// - Parameters:
    ///   - content: The dataset.
    ///   - id: The id.
    ///   - name: The dataset's name.
    ///   - provenance: How it was made, if it wasn't imported.
    /// - Returns: The open dataset.
    func restore(_ content: any CapabilityDataset, id: String, name: String, provenance: Provenance?)
        -> DatasetRecord {
        datasetCount = max(datasetCount + 1, Int(id.drop { !$0.isNumber }) ?? 0)
        let record = DatasetRecord(id: id, name: name, profile: content.profile, content: content,
                                   provenance: provenance)
        records.append(record)
        return record
    }

    /// Puts new contents in an open dataset, in its place.
    ///
    /// - Parameters:
    ///   - content: The new contents.
    ///   - id: The dataset's id.
    /// - Returns: The dataset as it is now, or `nil` if it isn't open.
    func replace(_ content: any CapabilityDataset, in id: String) -> DatasetRecord? {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return nil }
        let old = records[index]
        records[index] = DatasetRecord(id: id, name: old.name, profile: content.profile, content: content,
                                       provenance: old.provenance)
        return records[index]
    }

    /// Opens a dataset that belongs to another service, so that requests can compare with it. Close it afterwards.
    ///
    /// - Parameters:
    ///   - record: The dataset.
    ///   - id: What to call it here, unlike any id of this service's own.
    public func borrow(_ record: DatasetRecord, as id: String) {
        records.removeAll { $0.id == id }
        records.append(DatasetRecord(id: id, name: record.name, profile: record.profile, content: record.content,
                                     provenance: record.provenance))
    }

    /// Opens a dataset by making it again as it was made before.
    ///
    /// - Parameters:
    ///   - id: The id it had.
    ///   - name: Its name.
    ///   - provenance: How it was made.
    /// - Returns: The open dataset.
    /// - Throws: A `RequestProblem` if it can't be made any more, or `CancellationError`.
    func remake(id: String, name: String, by provenance: Provenance) async throws -> DatasetRecord {
        let provenance = catalog.current(provenance)
        guard let capability = catalog[id: provenance.capability] else {
            throw RequestProblem("There is no “\(provenance.capability)”.")
        }
        var source = try dataset(provenance.dataset)
        for step in provenance.steps { source = try await take(step, on: source).0 }
        var arguments = provenance.arguments
        let context = CapabilityContext(datasetName: source.name,
                                        others: try others(for: capability.description, &arguments),
                                        progress: { _ in })
        let content = source.content, settled = arguments
        let task = Task.detached { try capability.perform(content, settled, context: context) }
        let output = try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
        guard let made = output.dataset else { throw RequestProblem("“\(name)” couldn’t be made again.") }
        return restore(made.content, id: id, name: name, provenance: provenance)
    }

    // MARK: - Requests

    /// What can be done with a dataset, and why the rest of its kind's capabilities can't.
    ///
    /// - Parameter reference: The dataset's id or name.
    /// - Returns: Every capability for its kind, with the obstacle if there is one.
    /// - Throws: A `RequestProblem` if there is no match.
    public func capabilities(of reference: String) throws
        -> [(description: CapabilityDescription, obstacle: String?)] {
        let profile = try dataset(reference).profile
        return catalog.capabilities.map(\.description).filter { $0.accepts == profile.kind }.map {
            ($0, $0.obstacle(for: profile))
        }
    }

    /// Carries out a request. Cancelling the task cancels it.
    ///
    /// - Parameters:
    ///   - capability: The capability's id.
    ///   - reference: The dataset's id or name.
    ///   - options: The options, by name; those left out take their defaults.
    ///   - steps: Choices of part of the dataset, such as `filter_populations`, for this request only (default none).
    ///   - stop: Asks a permutation test to finish with the permutations it has drawn, once its estimates have been
    ///     shown (default never).
    ///   - progress: Told the share done, from 0 to 1 (default ignored).
    ///   - updates: Given the estimates before they are tested, and the permuted values as they are drawn (default
    ///     ignored).
    /// - Returns: The result, and the dataset it made if any.
    /// - Throws: A `RequestProblem` saying what is wrong and what is allowed, or `CancellationError`.
    public func run(_ capability: String, on reference: String, options: [String: JSONValue] = [:],
                    after steps: [RequestStep] = [], stop: StopSignal? = nil,
                    progress: @escaping @Sendable (Double) -> Void = { _ in },
                    updates: @escaping @Sendable (CapabilityUpdate) -> Void = { _ in }) async throws -> ServiceReply {
        let (id, options) = catalog.current(capability, options)
        guard let capability = catalog[id: id] else { throw RequestProblem("There is no “\(id)”.") }
        let description = capability.description
        let source = try dataset(reference)
        let (record, taken, notes) = try await prepare(source, by: steps)
        if let obstacle = description.obstacle(for: record.profile) {
            throw RequestProblem(parameter: "dataset", obstacle)
        }
        var arguments = try description.settle(options, for: record.profile)
        let others = try others(for: description, &arguments)
        let context = CapabilityContext(datasetName: record.name, others: others, stop: stop, progress: progress,
                                        updates: updates)
        let content = record.content, settled = arguments
        // Analyses compute for a while without suspending, so they run away from this actor.
        let task = Task.detached { try capability.perform(content, settled, context: context) }
        let outcome = await withTaskCancellationHandler { await task.result } onCancel: { task.cancel() }
        // An analysis stopped early may say it couldn't be computed, so cancellation comes first.
        try Task.checkCancellation()
        let output = try outcome.get()
        arguments.values.merge(output.used) { given, _ in given }
        arguments.values.merge(output.changed) { _, changed in changed }

        let provenance = Provenance(dataset: record.id, steps: taken, capability: description.id,
                                    arguments: arguments)
        var result = output.result
        result.request = description.requestLine(named(arguments, for: description), dataset: record.name)
        result.provenance = provenance
        result.notes = notes + result.notes
        resultCount += 1
        let reply = ServiceReply(id: "r\(resultCount)", result: result, dataset: output.dataset.map {
            add($0.content, name: $0.name, provenance: provenance)
        })
        replies.append(reply)
        if replies.count > Self.resultLimit { replies.removeFirst() }
        return reply
    }

    /// Takes the part of a dataset that a request is about, without opening it as another dataset.
    ///
    /// - Returns: The part under the same id, the steps with their options settled, and what each step did.
    private func prepare(_ source: DatasetRecord, by steps: [RequestStep]) async throws
        -> (record: DatasetRecord, steps: [Provenance.Step], notes: [ResultNote]) {
        var record = source, taken: [Provenance.Step] = [], notes: [ResultNote] = []
        for step in steps {
            guard let description = catalog[id: step.capability]?.description, description.makes == description.accepts,
                  description.accepts == source.profile.kind else {
                throw RequestProblem("“\(step.capability)” can’t choose part of this dataset.")
            }
            if let obstacle = description.obstacle(for: record.profile) {
                throw RequestProblem(parameter: "dataset", obstacle)
            }
            let settled = Provenance.Step(capability: step.capability,
                                          arguments: try description.settle(step.options, for: record.profile))
            let output: CapabilityOutput
            (record, output) = try await take(settled, on: record)
            taken.append(settled)
            // What choosing the data found is part of how the analysis of them was done.
            notes += output.result.blocks.compactMap { if case .text(let text) = $0 { .method(text) } else { nil } }
                + output.result.notes.map { $0.kind == .warning ? $0 : .method($0.text) }
        }
        return (record, taken, notes)
    }

    /// Carries out one condition of a request. The dataset it gives isn't opened.
    private func take(_ step: Provenance.Step, on record: DatasetRecord) async throws
        -> (DatasetRecord, CapabilityOutput) {
        guard let capability = catalog[id: step.capability] else {
            throw RequestProblem("There is no “\(step.capability)”.")
        }
        let context = CapabilityContext(datasetName: record.name, others: [:], progress: { _ in })
        let content = record.content
        let task = Task.detached { try capability.perform(content, step.arguments, context: context) }
        let output = try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
        guard let made = output.dataset else { throw RequestProblem("“\(step.capability)” gave no data.") }
        return (DatasetRecord(id: record.id, name: made.name, profile: made.content.profile, content: made.content,
                              provenance: record.provenance), output)
    }

    /// The options with each other dataset's name beside its id, for the request line.
    private func named(_ arguments: CapabilityArguments, for description: CapabilityDescription)
        -> CapabilityArguments {
        var arguments = arguments
        for parameter in description.parameters {
            if case .dataset = parameter.values, let id = arguments.text(parameter.name),
               let record = try? dataset(id) {
                arguments.values[parameter.name] = .text("\(record.name) (\(id))")
            }
        }
        return arguments
    }

    /// Finds an earlier result.
    ///
    /// - Parameter id: Its id.
    /// - Returns: The result.
    /// - Throws: A `RequestProblem` if there is none, or it is too old to have been kept.
    public func result(_ id: String) throws -> ResultDocument {
        guard let reply = replies.first(where: { $0.id == id }) else {
            throw RequestProblem(parameter: "result", "There is no result “\(id)”. The last \(Self.resultLimit) are "
                                 + "kept.")
        }
        return reply.result
    }

    /// Resolves the other datasets a request names, replacing each reference with the dataset's id.
    private func others(for description: CapabilityDescription, _ arguments: inout CapabilityArguments) throws
        -> [String: any CapabilityDataset] {
        var others: [String: any CapabilityDataset] = [:]
        for parameter in description.parameters {
            guard case .dataset(let kind) = parameter.values, let reference = arguments.text(parameter.name) else {
                continue
            }
            let record = try dataset(reference)
            guard record.profile.kind == kind else {
                throw RequestProblem(parameter: parameter.name, "“\(parameter.name)” must be a "
                                     + "\(kind.rawValue) dataset, "
                                     + "and \(record.id) is a \(record.profile.kind.rawValue) dataset.")
            }
            arguments.values[parameter.name] = .text(record.id)
            others[parameter.name] = record.content
        }
        return others
    }
}
