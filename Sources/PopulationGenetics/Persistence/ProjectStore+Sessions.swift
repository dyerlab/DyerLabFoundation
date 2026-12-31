//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProjectStore+Sessions.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension ProjectStore {

    /// Adds the `.requests` component to an open file made without it. Does nothing if the file has it.
    ///
    /// - Throws: ``PersistenceError/readOnly``, ``PersistenceError/notOpen`` or
    ///   ``PersistenceError/sqliteError(code:message:)``.
    public func installRequests() async throws {
        guard mode == .readWrite else { throw PersistenceError.readOnly }
        let connection = try requireConnection()
        guard !presentComponents.contains(.requests) else { return }
        try connection.beginTransaction()
        do {
            try RequestsSchemaComponent.createSchema(in: connection)
            try connection.commit()
        } catch {
            try? connection.rollback()
            throw error
        }
        markPresent(.requests)
    }

    /// How many rows have been written since the file was opened, for telling whether there is anything to save.
    ///
    /// - Returns: The count.
    /// - Throws: ``PersistenceError/notOpen``.
    public func changeCount() throws -> Int { try requireConnection().changeCount }

    /// Copies the file as it stands. No write can be under way, because the store carries them out one at a time.
    ///
    /// - Parameters:
    ///   - source: The open file.
    ///   - destination: Where the copy goes, which must not exist.
    /// - Throws: ``PersistenceError/notOpen``, or a file error.
    public func copy(_ source: URL, to destination: URL) throws {
        try requireConnection().checkpointAndTruncateWAL()
        try FileManager.default.copyItem(at: source, to: destination)
    }
}
