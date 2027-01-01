//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProjectStore+Log.swift
//  PopulationGenetics
//
//  Read/write access to the `.log` component's `log_entries` table — a
//  generic, append-only running log of timestamped notes (file I/O,
//  warnings, errors, documented assumptions, ...) recorded alongside a
//  project's data. Mirrors `ProjectStore+Results.swift`'s shape (ordinal PK
//  for insertion order, uuid for stable identity).
//
//  Created by Rodney Dyer on 2026.07.25.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen
import Matrix

extension ProjectStore {

    /// Appends one log entry. Entries are never updated in place; each call adds a new row.
    ///
    /// - Parameter entry: The entry to append.
    /// - Throws: ``PersistenceError/readOnly`` for a read-only store, ``PersistenceError/componentNotPresent(_:)``
    ///   without a `.log` component, ``PersistenceError/notOpen``, or ``PersistenceError/sqliteError(code:message:)``.
    public func appendLog(_ entry: LogEntry) async throws {
        try await appendLog([entry])
    }

    /// Appends several log entries in order, in one transaction: all are
    /// added or none are.
    ///
    /// - Parameter entries: The entries to append.
    /// - Throws: As ``appendLog(_:)-(LogEntry)``.
    public func appendLog(_ entries: [LogEntry]) async throws {
        guard mode == .readWrite else { throw PersistenceError.readOnly }
        try requireComponent(.log, "log")
        let connection = try requireConnection()
        try connection.beginTransaction()
        do {
            for entry in entries { try insertLog(entry, connection: connection) }
            try setMetaFlag(LogSchemaComponent.hasFlagKey, to: true, connection: connection)
            try connection.commit()
        } catch {
            try? connection.rollback()
            throw error
        }
    }

    /// Adds an entry to the end of the log.
    private func insertLog(_ entry: LogEntry, connection: SQLiteConnection) throws {
        let ordinal = try nextLogOrdinal(connection: connection)
        let stmt = try connection.prepare("""
            INSERT INTO log_entries (ordinal, uuid, timestamp, log_type, analysis_tag, message)
            VALUES (?, ?, ?, ?, ?, ?)
            """)
        stmt.bind(ordinal, at: 1)
        stmt.bind(entry.id.uuidString, at: 2)
        stmt.bind(ISO8601DateFormatter().string(from: entry.timestamp), at: 3)
        stmt.bind(entry.logType.rawValue, at: 4)
        stmt.bindOptional(entry.analysisTag?.rawValue, at: 5)
        stmt.bind(entry.message, at: 6)
        _ = try stmt.step()
    }

    /// All log entries, in the order they were added.
    ///
    /// - Returns: The stored entries.
    /// - Throws: ``PersistenceError/componentNotPresent(_:)`` without a `.log` component,
    ///   ``PersistenceError/notOpen``, ``PersistenceError/corruptData(_:)`` for an unreadable row, or
    ///   ``PersistenceError/sqliteError(code:message:)``.
    public func logEntries() async throws -> [LogEntry] {
        try requireComponent(.log, "log")
        let connection = try requireConnection()
        let stmt = try connection.prepare("""
            SELECT uuid, timestamp, log_type, analysis_tag, message FROM log_entries ORDER BY ordinal
            """)
        let formatter = ISO8601DateFormatter()
        var out: [LogEntry] = []
        while try stmt.step() {
            out.append(try makeLogEntry(stmt: stmt, formatter: formatter))
        }
        return out
    }

    /// The position after the last entry's.
    private func nextLogOrdinal(connection: SQLiteConnection) throws -> Int {
        let stmt = try connection.prepare("SELECT COALESCE(MAX(ordinal), -1) + 1 FROM log_entries")
        _ = try stmt.step()
        return stmt.columnInt(at: 0)
    }

    /// The log entry in the current row.
    private func makeLogEntry(stmt: Statement, formatter: ISO8601DateFormatter) throws -> LogEntry {
        let uuidString = stmt.columnText(at: 0)
        guard let uuid = UUID(uuidString: uuidString) else {
            throw PersistenceError.corruptData("invalid log entry uuid: \(uuidString)")
        }
        let timestampString = stmt.columnText(at: 1)
        guard let timestamp = formatter.date(from: timestampString) else {
            throw PersistenceError.corruptData("invalid log entry timestamp: \(timestampString)")
        }
        let analysisTag = stmt.columnIsNull(at: 3) ? nil : AnalysisTag(stmt.columnText(at: 3))
        return LogEntry(id: uuid, timestamp: timestamp, logType: LogType(stmt.columnText(at: 2)),
                         analysisTag: analysisTag, message: stmt.columnText(at: 4))
    }
}
