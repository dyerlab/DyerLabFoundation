//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProjectStore.swift
//  PopulationGenetics
//
//  A SQLite-backed store for a project's data: genetic data, a population
//  graph, results/images, a log, generic named matrices, and raster layers — six equal,
//  independently optional components (`StoreComponents`). No component is
//  privileged; a file can hold any subset, including zero genetic data.
//
//  An actor, so a downstream document (`NSDocument`/`UIDocument`) can hold
//  one and `await` its methods from any context without hand-rolled locking;
//  this package stays platform-neutral and does not import AppKit/UIKit
//  itself. Hold one `ProjectStore` open across a document's session — via
//  `openOrCreate(at:)` — rather than reaching for `create(overwrite:true)`
//  on every save, which destroys the file and any component data a caller
//  isn't currently touching.
//
//  Created by Rodney Dyer on 2026.07.25.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph

/// A SQLite-backed store for a project's genetic data, population graph,
/// results/images, log, and generic named matrices.
public actor ProjectStore {

    /// Whether a connection was opened for reading only or for reading and writing.
    public enum OpenMode: Sendable {
        /// The connection permits reads but rejects writes.
        case readOnly
        /// The connection permits both reads and writes.
        case readWrite
    }

    /// The open file; `nil` when the store is closed.
    private var connection: SQLiteConnection?
    /// Whether the open file can be written.
    var mode: OpenMode = .readWrite

    /// Which components are present in the currently open file. Computed
    /// once at `create`/`open` time; fixed for the lifetime of a connection.
    public private(set) var presentComponents: StoreComponents = []
    /// Whether the `matrices` table has its `spec` column: false only for a version 1 file opened read-only.
    private(set) var matricesHaveSpec = true

    /// Creates a store with no open connection. Call `create(at:overwrite:...)`,
    /// `open(at:mode:)`, or `openOrCreate(at:...)` before using it.
    public init() {}

    /// Creates a brand-new SQLite file with `meta`, `project_metadata` and the
    /// requested components' schemas installed.
    ///
    /// - Parameters:
    ///   - url: Destination file URL.
    ///   - overwrite: When `true`, removes any existing file at `url` first. When
    ///     `false` (default), throws `.cannotOpen` if a file already exists there.
    ///   - components: Which data components to create. Defaults to `.all`.
    ///   - projectName: The project's name, written unconditionally regardless
    ///     of which components are included.
    ///   - species: Optional species this project concerns.
    ///   - description: Optional free-text description of the project.
    ///   - metadata: App-defined project metadata to start with. The identity arguments above
    ///     win over the same ``MetadataKey`` keys here, and empty values are dropped.
    /// - Throws: ``PersistenceError/cannotOpen(_:)`` if the file exists (and `overwrite` is `false`) or can't be
    ///   created, or ``PersistenceError/sqliteError(code:message:)`` if installing a schema fails.
    public func create(at url: URL, overwrite: Bool = false, components: StoreComponents = .all,
                        projectName: String, species: String? = nil, description: String? = nil,
                        metadata: [String: String] = [:]) async throws {
        if overwrite {
            try? FileManager.default.removeItem(at: url)
        } else if FileManager.default.fileExists(atPath: url.path) {
            throw PersistenceError.cannotOpen("file already exists at \(url.path)")
        }
        let newConnection = SQLiteConnection()
        try newConnection.open(at: url, mode: .readWriteCreate)
        try newConnection.execute("""
            CREATE TABLE meta (
                key   TEXT PRIMARY KEY,
                value TEXT NOT NULL
            )
            """)
        try writeCreatedAt(connection: newConnection)
        try ProjectMetadataSchema.createSchema(
            in: newConnection,
            values: Self.initialMetadata(metadata, projectName: projectName, species: species,
                                         description: description))
        if components.contains(.geneticData) { try GeneticDataSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.graph) { try GraphSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.results) { try ResultsSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.log) { try LogSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.matrices) { try MatricesSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.rasters) { try RastersSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.figures) { try FiguresSchemaComponent.createSchema(in: newConnection) }
        if components.contains(.requests) { try RequestsSchemaComponent.createSchema(in: newConnection) }
        connection = newConnection
        presentComponents = components
        matricesHaveSpec = true
        mode = .readWrite
    }

    /// Opens an existing SQLite file, validating the schema version of
    /// whichever components are present.
    ///
    /// - Parameters:
    ///   - url: The project file's location.
    ///   - mode: `.readWrite` (default) or `.readOnly`.
    /// - Throws: ``PersistenceError/cannotOpen(_:)`` if the file can't be opened,
    ///   ``PersistenceError/schemaVersionMismatch(found:expected:)`` or ``PersistenceError/corruptData(_:)``
    ///   for a component with a bad version row, or ``PersistenceError/sqliteError(code:message:)``.
    public func open(at url: URL, mode: OpenMode = .readWrite) async throws {
        let newConnection = SQLiteConnection()
        try newConnection.open(at: url, mode: mode == .readOnly ? .readOnly : .readWrite)
        var found: StoreComponents = []
        if try GeneticDataSchemaComponent.isPresent(in: newConnection) {
            try GeneticDataSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.geneticData)
        }
        if try GraphSchemaComponent.isPresent(in: newConnection) {
            try GraphSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.graph)
        }
        if try ResultsSchemaComponent.isPresent(in: newConnection) {
            try ResultsSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.results)
        }
        if try LogSchemaComponent.isPresent(in: newConnection) {
            try LogSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.log)
        }
        if try MatricesSchemaComponent.isPresent(in: newConnection) {
            let version = try MatricesSchemaComponent.validateSchemaVersion(of: newConnection)
            if mode == .readWrite { try MatricesSchemaComponent.migrate(newConnection, from: version) }
            matricesHaveSpec = mode == .readWrite || version >= 2
            found.insert(.matrices)
        }
        if try RastersSchemaComponent.isPresent(in: newConnection) {
            try RastersSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.rasters)
        }
        if try FiguresSchemaComponent.isPresent(in: newConnection) {
            try FiguresSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.figures)
        }
        if try RequestsSchemaComponent.isPresent(in: newConnection) {
            try RequestsSchemaComponent.validateSchemaVersion(of: newConnection)
            found.insert(.requests)
        }
        connection = newConnection
        presentComponents = found
        self.mode = mode
    }

    /// Opens `url` read-write if it already exists (component/project
    /// arguments are ignored in that case), or creates it otherwise.
    ///
    /// This is the entry point a long-lived document session should hold
    /// across its lifetime, instead of `create(overwrite:true)`, which
    /// destroys the file — and every component's data — on every save.
    ///
    /// - Parameters:
    ///   - url: The project file's location.
    ///   - components: Components to create for a new file (default `.all`).
    ///   - projectName: The project's name for a new file; required when the file doesn't exist.
    ///   - species: The species, for a new file.
    ///   - description: A description, for a new file.
    ///   - metadata: App-defined project metadata, for a new file.
    /// - Throws: `.cannotOpen` if the file doesn't exist and `projectName` is `nil`, plus the errors of
    ///   ``open(at:mode:)`` or ``create(at:overwrite:components:projectName:species:description:metadata:)``.
    public func openOrCreate(at url: URL, components: StoreComponents = .all, projectName: String? = nil,
                              species: String? = nil, description: String? = nil,
                              metadata: [String: String] = [:]) async throws {
        if FileManager.default.fileExists(atPath: url.path) {
            try await open(at: url, mode: .readWrite)
        } else {
            guard let projectName else {
                throw PersistenceError.cannotOpen("projectName is required to create a new project at \(url.path)")
            }
            try await create(at: url, overwrite: false, components: components, projectName: projectName,
                              species: species, description: description, metadata: metadata)
        }
    }

    /// Closes the connection, checkpointing the WAL first so the file left on
    /// disk is self-contained. Safe to call multiple times or when not open.
    public func close() async {
        if let connection {
            try? connection.checkpointAndTruncateWAL()
            connection.close()
        }
        connection = nil
        presentComponents = []
    }

    /// Notes a component added to the open file.
    ///
    /// - Parameter component: The component.
    func markPresent(_ component: StoreComponents) { presentComponents.insert(component) }

    /// The open file.
    ///
    /// - Returns: The connection to it.
    /// - Throws: ``PersistenceError/notOpen`` if the store is closed.
    func requireConnection() throws -> SQLiteConnection {
        guard let connection else { throw PersistenceError.notOpen }
        return connection
    }

    /// Throws `.componentNotPresent` unless `component` was created for this file.
    ///
    /// - Parameters:
    ///   - component: The component the caller needs.
    ///   - label: The component's name for the error message.
    /// - Throws: ``PersistenceError/componentNotPresent(_:)`` if the file lacks `component`.
    func requireComponent(_ component: StoreComponents, _ label: String) throws {
        guard presentComponents.contains(component) else {
            throw PersistenceError.componentNotPresent(label)
        }
    }

    /// Records when the file was made.
    private func writeCreatedAt(connection: SQLiteConnection) throws {
        let stmt = try connection.prepare("INSERT INTO meta (key, value) VALUES (?, ?)")
        stmt.bind("created_at", at: 1)
        stmt.bind(ISO8601DateFormatter().string(from: Date()), at: 2)
        _ = try stmt.step()
    }

    /// One-shot convenience: creates (overwriting) a new file with only the
    /// `.geneticData` component and writes `matrix` to it. Destructive —
    /// discards any existing graph/results/log/matrices at `url`. Intended
    /// for one-shot export or tests, not a document's save path; hold a
    /// store open via `openOrCreate(at:)` and call `writeGeneticData`/
    /// `writeGraph`/`addResult`/`appendLog`/`addMatrix` instead if the file
    /// may already carry other components.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes to store.
    ///   - parentage: The parentage design, if any.
    ///   - strata: Each individual's stratum lineage, keyed by `Individual.id`.
    ///   - projectName: The project's name.
    ///   - species: The species, if any.
    ///   - description: A description, if any.
    ///   - url: Destination file URL; any existing file is replaced.
    /// - Throws: The errors of ``create(at:overwrite:components:projectName:species:description:metadata:)`` and
    ///   ``writeGeneticData(matrix:parentage:strata:)``.
    public static func save(_ matrix: GenotypeMatrix, parentage: ParentageDesign? = nil,
                             strata: [UUID: [StratumReference]] = [:],
                             projectName: String, species: String? = nil, description: String? = nil,
                             to url: URL) async throws {
        let store = ProjectStore()
        try await store.create(at: url, overwrite: true, components: .geneticData, projectName: projectName,
                                species: species, description: description)
        try await store.writeGeneticData(matrix: matrix, parentage: parentage, strata: strata)
        await store.close()
    }

    /// One-shot convenience: opens `url` read-only and returns the full genetic dataset.
    ///
    /// - Parameter url: The project file's location.
    /// - Returns: The file's matrix, parentage design and strata.
    /// - Throws: The errors of ``open(at:mode:)`` and ``readDataset()``.
    public static func load(from url: URL) async throws -> ImportedDataset {
        let store = ProjectStore()
        try await store.open(at: url, mode: .readOnly)
        let dataset = try await store.readDataset()
        await store.close()
        return dataset
    }
}
