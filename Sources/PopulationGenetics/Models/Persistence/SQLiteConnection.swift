//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SQLiteConnection.swift
//  PopulationGenetics
//
//  A thin wrapper around the raw SQLite3 C API. Isolates every `sqlite3_*`
//  call so the schema-encoding/decoding code above it stays readable. Not
//  thread-safe on its own; callers (e.g. `ProjectStore`, an actor)
//  are responsible for serializing access.
//
//  Created by Rodney Dyer on 2026.07.14.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SQLite3

/// A single open connection to a SQLite database file.
final class SQLiteConnection {

    /// What may be done with a file.
    enum OpenMode: Sendable {
        /// Reading a file that exists.
        case readOnly
        /// Reading and writing a file that exists.
        case readWrite
        /// Reading and writing a file, which is made if it doesn't exist.
        case readWriteCreate
    }

    /// SQLite's own handle; `nil` when closed.
    private var db: OpaquePointer?

    /// Whether a file is open.
    var isOpen: Bool { db != nil }

    /// Opens a file.
    ///
    /// - Parameters:
    ///   - url: Where the file is.
    ///   - mode: What may be done with it.
    /// - Throws: ``PersistenceError/cannotOpen(_:)`` if SQLite can't open it.
    func open(at url: URL, mode: OpenMode) throws {
        let flags: Int32
        switch mode {
        case .readOnly: flags = SQLITE_OPEN_READONLY
        case .readWrite: flags = SQLITE_OPEN_READWRITE
        case .readWriteCreate: flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
        }
        var handle: OpaquePointer?
        let result = sqlite3_open_v2(url.path, &handle, flags, nil)
        guard result == SQLITE_OK, let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unable to open database at \(url.path)"
            if let handle { sqlite3_close(handle) }
            throw PersistenceError.cannotOpen(message)
        }
        self.db = handle
    }

    /// Closes the file, if one is open.
    func close() {
        guard let db else { return }
        sqlite3_close(db)
        self.db = nil
    }

    deinit {
        if let db { sqlite3_close(db) }
    }

    /// How many rows this connection has written.
    var changeCount: Int { db.map { Int(sqlite3_total_changes64($0)) } ?? 0 }

    /// Runs SQL that returns no rows.
    ///
    /// - Parameter sql: One or more statements.
    /// - Throws: ``PersistenceError/notOpen`` if no file is open, or ``PersistenceError/sqliteError(code:message:)`` if
    ///   SQLite refuses.
    func execute(_ sql: String) throws {
        guard let db else { throw PersistenceError.notOpen }
        var errMsg: UnsafeMutablePointer<Int8>?
        let result = sqlite3_exec(db, sql, nil, nil, &errMsg)
        guard result == SQLITE_OK else {
            let message = errMsg.map { String(cString: $0) } ?? "unknown SQLite error"
            sqlite3_free(errMsg)
            throw PersistenceError.sqliteError(code: result, message: message)
        }
    }

    /// Prepares a statement to bind values to and step through.
    ///
    /// - Parameter sql: The statement, with `?` for each value.
    /// - Returns: The statement.
    /// - Throws: ``PersistenceError/notOpen`` if no file is open, or ``PersistenceError/sqliteError(code:message:)`` if
    ///   the SQL is wrong.
    func prepare(_ sql: String) throws -> Statement {
        guard let db else { throw PersistenceError.notOpen }
        var handle: OpaquePointer?
        let result = sqlite3_prepare_v2(db, sql, -1, &handle, nil)
        guard result == SQLITE_OK, let handle else {
            let message = String(cString: sqlite3_errmsg(db))
            throw PersistenceError.sqliteError(code: result, message: message)
        }
        return Statement(handle: handle, db: db)
    }

    /// Starts a transaction, taking the right to write straight away.
    ///
    /// - Throws: ``PersistenceError`` if another connection is writing or no file is open.
    func beginTransaction() throws { try execute("BEGIN IMMEDIATE") }

    /// Keeps the transaction's changes.
    ///
    /// - Throws: ``PersistenceError`` if they can't be written.
    func commit() throws { try execute("COMMIT") }

    /// Undoes the transaction's changes.
    ///
    /// - Throws: ``PersistenceError`` if there is no transaction.
    func rollback() throws { try execute("ROLLBACK") }

    /// Sets SQLite's own version number for the file.
    ///
    /// - Parameter version: The version.
    /// - Throws: ``PersistenceError`` if the file can't be written.
    func setUserVersion(_ version: Int32) throws {
        try execute("PRAGMA user_version = \(version)")
    }

    /// Reads SQLite's own version number for the file.
    ///
    /// - Returns: The version, 0 if none was set.
    /// - Throws: ``PersistenceError`` if the file can't be read.
    func userVersion() throws -> Int32 {
        let stmt = try prepare("PRAGMA user_version")
        _ = try stmt.step()
        return stmt.columnInt32(at: 0)
    }

    /// Checkpoints the WAL back into the main file and truncates it, so the
    /// file left on disk after `close()` has no `-wal`/`-shm` sidecars.
    ///
    /// - Throws: ``PersistenceError/notOpen`` or ``PersistenceError/sqliteError(code:message:)``.
    func checkpointAndTruncateWAL() throws {
        try execute("PRAGMA wal_checkpoint(TRUNCATE)")
    }
}
