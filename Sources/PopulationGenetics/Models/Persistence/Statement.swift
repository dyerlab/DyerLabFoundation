//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Statement.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.07.14.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SQLite3

/// A prepared SQLite statement. Bind parameters are 1-based, matching the
/// SQLite C API convention.
final class Statement {

    /// SQLite's `SQLITE_TRANSIENT`: tells `sqlite3_bind_text`/`_blob` to copy the bytes immediately.
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// SQLite's own handle for the statement.
    fileprivate let handle: OpaquePointer
    /// The database it belongs to, which holds the error messages.
    private let db: OpaquePointer

    /// Wraps a prepared statement, which is released with this object.
    ///
    /// - Parameters:
    ///   - handle: The statement.
    ///   - db: The database it belongs to.
    init(handle: OpaquePointer, db: OpaquePointer) {
        self.handle = handle
        self.db = db
    }

    deinit {
        sqlite3_finalize(handle)
    }

    /// Clears the bound values, so that the statement can run again.
    func reset() {
        sqlite3_reset(handle)
        sqlite3_clear_bindings(handle)
    }

    // MARK: - Binding

    /// Binds an integer.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bind(_ value: Int, at index: Int32) {
        sqlite3_bind_int64(handle, index, Int64(value))
    }

    /// Binds a floating-point number. SQLite stores `.nan` as NULL.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bind(_ value: Double, at index: Int32) {
        sqlite3_bind_double(handle, index, value)
    }

    /// Binds text.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bind(_ value: String, at index: Int32) {
        sqlite3_bind_text(handle, index, value, -1, Self.transient)
    }

    /// Binds bytes.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bind(_ value: [UInt8], at index: Int32) {
        value.withUnsafeBytes { buf in
            _ = sqlite3_bind_blob(handle, index, buf.baseAddress, Int32(buf.count), Self.transient)
        }
    }

    /// Binds NULL.
    ///
    /// - Parameter index: The `?` it takes the place of, counting from 1.
    func bindNull(at index: Int32) {
        sqlite3_bind_null(handle, index)
    }

    /// Binds an integer, or NULL.
    ///
    /// - Parameters:
    ///   - value: The value; `nil` is NULL.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bindOptional(_ value: Int?, at index: Int32) {
        if let value { bind(value, at: index) } else { bindNull(at: index) }
    }

    /// Binds a floating-point number, or NULL.
    ///
    /// - Parameters:
    ///   - value: The value; `nil` is NULL.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bindOptional(_ value: Double?, at index: Int32) {
        if let value { bind(value, at: index) } else { bindNull(at: index) }
    }

    /// Binds text, or NULL.
    ///
    /// - Parameters:
    ///   - value: The value; `nil` is NULL.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bindOptional(_ value: String?, at index: Int32) {
        if let value { bind(value, at: index) } else { bindNull(at: index) }
    }

    /// Binds bytes, or NULL.
    ///
    /// - Parameters:
    ///   - value: The value; `nil` is NULL.
    ///   - index: The `?` it takes the place of, counting from 1.
    func bindOptional(_ value: [UInt8]?, at index: Int32) {
        if let value { bind(value, at: index) } else { bindNull(at: index) }
    }

    // MARK: - Stepping

    /// Runs the statement to its next row.
    ///
    /// - Returns: `true` at a row, or `false` when there are no more.
    /// - Throws: ``PersistenceError/sqliteError(code:message:)`` if the statement fails.
    @discardableResult
    func step() throws -> Bool {
        let result = sqlite3_step(handle)
        switch result {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        default:
            let message = String(cString: sqlite3_errmsg(db))
            throw PersistenceError.sqliteError(code: result, message: message)
        }
    }

    // MARK: - Column access (0-based, matching the SQLite C API convention)

    /// Whether a column of the current row is NULL.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: Whether it is NULL.
    func columnIsNull(at index: Int32) -> Bool {
        sqlite3_column_type(handle, index) == SQLITE_NULL
    }

    /// An integer from the current row.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, 0 if it is NULL.
    func columnInt(at index: Int32) -> Int {
        Int(sqlite3_column_int64(handle, index))
    }

    /// A 32-bit integer from the current row.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, 0 if it is NULL.
    func columnInt32(at index: Int32) -> Int32 {
        sqlite3_column_int(handle, index)
    }

    /// A floating-point number from the current row.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, 0 if it is NULL.
    func columnDouble(at index: Int32) -> Double {
        sqlite3_column_double(handle, index)
    }

    /// Text from the current row.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, empty if it is NULL.
    func columnText(at index: Int32) -> String {
        guard let cString = sqlite3_column_text(handle, index) else { return "" }
        return String(cString: cString)
    }

    /// Bytes from the current row.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, empty if it is NULL.
    func columnBlob(at index: Int32) -> [UInt8] {
        let count = Int(sqlite3_column_bytes(handle, index))
        guard count > 0, let bytes = sqlite3_column_blob(handle, index) else { return [] }
        let buffer = bytes.assumingMemoryBound(to: UInt8.self)
        return [UInt8](UnsafeBufferPointer(start: buffer, count: count))
    }

    /// An integer from the current row, or NULL.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, or `nil` if it is NULL.
    func columnOptionalInt(at index: Int32) -> Int? {
        columnIsNull(at: index) ? nil : columnInt(at: index)
    }

    /// A floating-point number from the current row, or NULL.
    ///
    /// - Parameter index: The column, counting from 0.
    /// - Returns: The value, or `nil` if it is NULL.
    func columnOptionalDouble(at index: Int32) -> Double? {
        columnIsNull(at: index) ? nil : columnDouble(at: index)
    }
}
