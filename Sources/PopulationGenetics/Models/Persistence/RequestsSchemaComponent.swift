//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestsSchemaComponent.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The tables of the `.requests` component: a file's datasets, the requests made of them, and the results.
///
/// They are a public format that R reads too, so they are plain SQL and JSON. `RequestStorage.md` specifies them;
/// a change here needs a change there, and a new version.
enum RequestsSchemaComponent {

    /// The version of the format, raised when a change would break programs that read it.
    static let currentSchemaVersion: Int32 = 1
    /// The key in `meta` that holds the version.
    static let metaVersionKey = "requests_schema_version"
    /// The key in `meta` that says whether there are any requests.
    static let hasFlagKey = "has_requests"

    /// The SQL that creates the tables.
    static let createStatements: [String] = [
        """
        CREATE TABLE datasets (
            id         TEXT PRIMARY KEY,
            ordinal    INTEGER NOT NULL UNIQUE,
            name       TEXT NOT NULL,
            kind       TEXT NOT NULL,
            counts     TEXT NOT NULL,
            source     TEXT NOT NULL,
            provenance TEXT,
            created_at TEXT NOT NULL
        )
        """,
        """
        CREATE TABLE dataset_columns (
            dataset_id TEXT NOT NULL,
            part       TEXT NOT NULL,
            position   INTEGER NOT NULL,
            name       TEXT NOT NULL,
            data       TEXT NOT NULL,
            PRIMARY KEY (dataset_id, part, position)
        )
        """,
        """
        CREATE TABLE requests (
            uuid       TEXT PRIMARY KEY,
            ordinal    INTEGER NOT NULL UNIQUE,
            dataset_id TEXT NOT NULL,
            prompt     TEXT NOT NULL,
            problem    TEXT,
            capability TEXT,
            options    TEXT NOT NULL,
            created_at TEXT NOT NULL
        )
        """,
        """
        CREATE TABLE request_results (
            uuid         TEXT PRIMARY KEY,
            request_uuid TEXT NOT NULL,
            position     INTEGER NOT NULL,
            kind         TEXT NOT NULL,
            title        TEXT NOT NULL,
            made_dataset TEXT,
            content      TEXT,
            created_at   TEXT NOT NULL,
            UNIQUE (request_uuid, position)
        )
        """,
    ]

    /// Creates the tables and records the component's version.
    ///
    /// - Parameter connection: The open connection to install into.
    /// - Throws: ``PersistenceError/sqliteError(code:message:)`` if a statement fails.
    static func createSchema(in connection: SQLiteConnection) throws {
        for statement in createStatements { try connection.execute(statement) }
        let stmt = try connection.prepare("INSERT INTO meta (key, value) VALUES (?, ?)")
        for (key, value) in [(metaVersionKey, String(currentSchemaVersion)), (hasFlagKey, "false")] {
            stmt.reset()
            stmt.bind(key, at: 1)
            stmt.bind(value, at: 2)
            _ = try stmt.step()
        }
    }

    /// The component's version in the file, or `nil` if the file doesn't have the component.
    ///
    /// - Parameter connection: The open connection to inspect.
    /// - Returns: The version text.
    /// - Throws: ``PersistenceError/sqliteError(code:message:)`` if the query fails.
    private static func version(in connection: SQLiteConnection) throws -> String? {
        let stmt = try connection.prepare("SELECT value FROM meta WHERE key = ?")
        stmt.bind(metaVersionKey, at: 1)
        return try stmt.step() ? stmt.columnText(at: 0) : nil
    }

    /// Whether the file has the component.
    ///
    /// - Parameter connection: The open connection to inspect.
    /// - Returns: `true` if it does.
    /// - Throws: ``PersistenceError/sqliteError(code:message:)`` if the query fails.
    static func isPresent(in connection: SQLiteConnection) throws -> Bool { try version(in: connection) != nil }

    /// Checks that this version can read the component.
    ///
    /// - Parameter connection: The open connection to inspect.
    /// - Throws: ``PersistenceError/schemaVersionMismatch(found:expected:)`` for a different version, or
    ///   ``PersistenceError/corruptData(_:)`` for an unreadable one.
    static func validateSchemaVersion(of connection: SQLiteConnection) throws {
        let text = try version(in: connection) ?? ""
        guard let found = Int32(text) else {
            throw PersistenceError.corruptData("invalid \(metaVersionKey) value: \(text)")
        }
        guard found == currentSchemaVersion else {
            throw PersistenceError.schemaVersionMismatch(found: found, expected: currentSchemaVersion)
        }
    }
}
