//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProjectStore+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

extension ProjectStore {

    // MARK: - Datasets

    /// Lists a dataset in the file, with its columns if that is where its data is.
    ///
    /// - Parameters:
    ///   - dataset: The dataset.
    ///   - parts: Its columns, for the source ``StoredDataset/Source/columns`` (default none).
    /// - Throws: ``PersistenceError/readOnly``, ``PersistenceError/componentNotPresent(_:)`` without a `.requests`
    ///   component, or ``PersistenceError/sqliteError(code:message:)``, also if the id is taken.
    public func addDataset(_ dataset: StoredDataset, parts: [StoredPart] = []) async throws {
        let columns = try parts.flatMap { part in
            try part.columns.enumerated().map { (part.name, $0.offset, $0.element.name, try Self.json($0.element)) }
        }
        let counts = try Self.json(dataset.counts), provenance = try dataset.provenance.map { try Self.json($0) }
        try writeRequests { connection in
            let stmt = try connection.prepare("""
                INSERT INTO datasets (id, ordinal, name, kind, counts, source, provenance, created_at)
                VALUES (?, (SELECT COALESCE(MAX(ordinal), -1) + 1 FROM datasets), ?, ?, ?, ?, ?, ?)
                """)
            stmt.bind(dataset.id, at: 1)
            stmt.bind(dataset.name, at: 2)
            stmt.bind(dataset.kind.rawValue, at: 3)
            stmt.bind(counts, at: 4)
            stmt.bind(dataset.source.rawValue, at: 5)
            stmt.bindOptional(provenance, at: 6)
            stmt.bind(dataset.createdAt.ISO8601Format(), at: 7)
            _ = try stmt.step()
            try Self.insert(columns, of: dataset.id, into: connection)
        }
    }

    /// Replaces a dataset's entry and columns, keeping its place.
    ///
    /// - Parameters:
    ///   - dataset: The dataset, with the id it has.
    ///   - parts: Its columns.
    /// - Throws: As ``addDataset(_:parts:)``.
    public func updateDataset(_ dataset: StoredDataset, parts: [StoredPart]) async throws {
        let counts = try Self.json(dataset.counts)
        let columns = try parts.flatMap { part in
            try part.columns.enumerated().map { (part.name, $0.offset, $0.element.name, try Self.json($0.element)) }
        }
        try writeRequests { connection in
            let stmt = try connection.prepare("UPDATE datasets SET name = ?, counts = ?, source = ? WHERE id = ?")
            stmt.bind(dataset.name, at: 1)
            stmt.bind(counts, at: 2)
            stmt.bind(dataset.source.rawValue, at: 3)
            stmt.bind(dataset.id, at: 4)
            _ = try stmt.step()
            let clear = try connection.prepare("DELETE FROM dataset_columns WHERE dataset_id = ?")
            clear.bind(dataset.id, at: 1)
            _ = try clear.step()
            try Self.insert(columns, of: dataset.id, into: connection)
        }
    }

    /// Removes a dataset from the file, with its columns and the requests made of it.
    ///
    /// - Parameter id: The dataset's id. Removing one that isn't there does nothing.
    /// - Throws: As ``addDataset(_:parts:)``.
    public func removeDataset(_ id: String) async throws {
        try writeRequests { connection in
            for sql in ["""
                DELETE FROM request_results WHERE request_uuid IN (SELECT uuid FROM requests WHERE dataset_id = ?)
                """, "DELETE FROM requests WHERE dataset_id = ?", "DELETE FROM dataset_columns WHERE dataset_id = ?",
                "DELETE FROM datasets WHERE id = ?"] {
                let stmt = try connection.prepare(sql)
                stmt.bind(id, at: 1)
                _ = try stmt.step()
            }
        }
    }

    /// Writes a dataset's columns.
    private static func insert(_ columns: [(part: String, position: Int, name: String, data: String)], of id: String,
                               into connection: SQLiteConnection) throws {
        let insert = try connection.prepare("""
            INSERT INTO dataset_columns (dataset_id, part, position, name, data) VALUES (?, ?, ?, ?, ?)
            """)
        for (part, position, name, data) in columns {
            insert.reset()
            insert.bind(id, at: 1)
            insert.bind(part, at: 2)
            insert.bind(position, at: 3)
            insert.bind(name, at: 4)
            insert.bind(data, at: 5)
            _ = try insert.step()
        }
    }

    /// The file's datasets, in the order they were made.
    ///
    /// - Returns: The datasets, without their data.
    /// - Throws: ``PersistenceError/componentNotPresent(_:)`` without a `.requests` component, or
    ///   ``PersistenceError/corruptData(_:)`` for an unreadable row.
    public func datasets() async throws -> [StoredDataset] {
        try requireComponent(.requests, "requests")
        let stmt = try requireConnection().prepare("""
            SELECT id, name, kind, counts, source, provenance, created_at FROM datasets ORDER BY ordinal
            """)
        var datasets: [StoredDataset] = []
        while try stmt.step() {
            datasets.append(StoredDataset(
                id: stmt.columnText(at: 0), name: stmt.columnText(at: 1),
                kind: DatasetKind(rawValue: stmt.columnText(at: 2)),
                counts: try Self.value(stmt.columnText(at: 3), "a dataset’s counts"),
                source: StoredDataset.Source(rawValue: stmt.columnText(at: 4)),
                provenance: stmt.columnIsNull(at: 5) ? nil
                    : try Self.value(stmt.columnText(at: 5), "a dataset’s provenance"),
                createdAt: try Self.date(stmt.columnText(at: 6))))
        }
        return datasets
    }

    /// The columns stored with a dataset.
    ///
    /// - Parameter id: The dataset's id.
    /// - Returns: Its parts, by name; none if its data is elsewhere.
    /// - Throws: ``PersistenceError/componentNotPresent(_:)`` without a `.requests` component, or
    ///   ``PersistenceError/corruptData(_:)`` for unreadable values.
    public func datasetParts(of id: String) async throws -> [StoredPart] {
        try requireComponent(.requests, "requests")
        let stmt = try requireConnection().prepare("""
            SELECT part, data FROM dataset_columns WHERE dataset_id = ? ORDER BY part, position
            """)
        stmt.bind(id, at: 1)
        var parts: [StoredPart] = []
        while try stmt.step() {
            let name = stmt.columnText(at: 0)
            let column: FigureColumn = try Self.value(stmt.columnText(at: 1), "a dataset’s column")
            if parts.last?.name == name {
                parts[parts.count - 1].columns.append(column)
            } else {
                parts.append(StoredPart(name: name, columns: [column]))
            }
        }
        return parts
    }

    // MARK: - Requests

    /// Adds a request and its results after those already in the file.
    ///
    /// - Parameter request: The request.
    /// - Throws: ``PersistenceError/readOnly``, ``PersistenceError/componentNotPresent(_:)`` without a `.requests`
    ///   component, or ``PersistenceError/sqliteError(code:message:)``. Nothing is written when it throws.
    public func appendRequest(_ request: StoredRequest) async throws {
        let options = try Self.json(request.options)
        let cards = try request.cards.map { card -> (kind: String, title: String, content: String?) in
            switch card.content {
            case .result(let result): ("result", result.title, try Self.json(result))
            case .map: ("map", "Map", nil)
            case .help(let help): ("help", "Help", try Self.json(help))
            case .unreadable: ("unreadable", "", nil)
            }
        }
        try writeRequests { connection in
            let stmt = try connection.prepare("""
                INSERT INTO requests (uuid, ordinal, dataset_id, prompt, problem, capability, options, created_at)
                VALUES (?, (SELECT COALESCE(MAX(ordinal), -1) + 1 FROM requests), ?, ?, ?, ?, ?, ?)
                """)
            stmt.bind(request.id.uuidString, at: 1)
            stmt.bind(request.dataset, at: 2)
            stmt.bind(request.prompt, at: 3)
            stmt.bindOptional(request.problem, at: 4)
            stmt.bindOptional(request.capability, at: 5)
            stmt.bind(options, at: 6)
            stmt.bind(request.createdAt.ISO8601Format(), at: 7)
            _ = try stmt.step()
            let insert = try connection.prepare("""
                INSERT INTO request_results (uuid, request_uuid, position, kind, title, made_dataset, content,
                                             created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """)
            for (position, card) in request.cards.enumerated() {
                insert.reset()
                insert.bind(card.id.uuidString, at: 1)
                insert.bind(request.id.uuidString, at: 2)
                insert.bind(position, at: 3)
                insert.bind(cards[position].kind, at: 4)
                insert.bind(cards[position].title, at: 5)
                insert.bindOptional(card.madeDataset, at: 6)
                insert.bindOptional(cards[position].content, at: 7)
                insert.bind(card.createdAt.ISO8601Format(), at: 8)
                _ = try insert.step()
            }
        }
    }

    /// Removes one result, and its request if that leaves it with none. Datasets it made stay.
    ///
    /// - Parameters:
    ///   - id: The result's id. Removing one that isn't there does nothing.
    ///   - request: The id of its request.
    /// - Throws: As ``appendRequest(_:)``.
    public func removeResult(_ id: UUID, of request: UUID) async throws {
        try writeRequests { connection in
            let result = try connection.prepare("DELETE FROM request_results WHERE uuid = ? AND request_uuid = ?")
            result.bind(id.uuidString, at: 1)
            result.bind(request.uuidString, at: 2)
            _ = try result.step()
            let empty = try connection.prepare("""
                DELETE FROM requests WHERE uuid = ?
                AND NOT EXISTS (SELECT 1 FROM request_results WHERE request_uuid = requests.uuid)
                """)
            empty.bind(request.uuidString, at: 1)
            _ = try empty.step()
        }
    }

    /// Every request in the file, oldest first, with its results.
    ///
    /// - Returns: The requests. A result this version can't read is ``StoredCard/Content/unreadable``.
    /// - Throws: ``PersistenceError/componentNotPresent(_:)`` without a `.requests` component, or
    ///   ``PersistenceError/corruptData(_:)`` for an unreadable request.
    public func requests() async throws -> [StoredRequest] {
        try requireComponent(.requests, "requests")
        let connection = try requireConnection()
        var cards: [String: [StoredCard]] = [:]
        let results = try connection.prepare("""
            SELECT uuid, request_uuid, kind, made_dataset, content, created_at FROM request_results
            ORDER BY request_uuid, position
            """)
        while try results.step() {
            let content: StoredCard.Content
            switch results.columnText(at: 2) {
            case "map": content = .map
            case "result":
                let result: ResultDocument? = try? Self.value(results.columnText(at: 4), "a result")
                content = result.map(StoredCard.Content.result) ?? .unreadable
            case "help":
                let help: HelpReference? = try? Self.value(results.columnText(at: 4), "a help topic")
                content = help.map(StoredCard.Content.help) ?? .unreadable
            default: content = .unreadable
            }
            cards[results.columnText(at: 1), default: []].append(StoredCard(
                id: UUID(uuidString: results.columnText(at: 0)) ?? UUID(), content: content,
                madeDataset: results.columnIsNull(at: 3) ? nil : results.columnText(at: 3),
                createdAt: try Self.date(results.columnText(at: 5))))
        }
        let stmt = try connection.prepare("""
            SELECT uuid, dataset_id, prompt, problem, capability, options, created_at FROM requests ORDER BY ordinal
            """)
        var requests: [StoredRequest] = []
        while try stmt.step() {
            let id = stmt.columnText(at: 0)
            requests.append(StoredRequest(
                id: UUID(uuidString: id) ?? UUID(), dataset: stmt.columnText(at: 1), prompt: stmt.columnText(at: 2),
                problem: stmt.columnIsNull(at: 3) ? nil : stmt.columnText(at: 3),
                capability: stmt.columnIsNull(at: 4) ? nil : stmt.columnText(at: 4),
                options: try Self.value(stmt.columnText(at: 5), "a request’s options"), cards: cards[id] ?? [],
                createdAt: try Self.date(stmt.columnText(at: 6))))
        }
        return requests
    }

    // MARK: - Reading and writing values

    /// Makes some changes to the requests in one transaction, undoing them all if one fails.
    private func writeRequests(_ write: (SQLiteConnection) throws -> Void) throws {
        guard mode == .readWrite else { throw PersistenceError.readOnly }
        try requireComponent(.requests, "requests")
        let connection = try requireConnection()
        try connection.beginTransaction()
        do {
            try write(connection)
            try setMetaFlag(RequestsSchemaComponent.hasFlagKey, to: true, connection: connection)
            try connection.commit()
        } catch {
            try? connection.rollback()
            throw error
        }
    }

    /// A value as JSON, always written the same way.
    private static func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// A value read from JSON; `what` names it if it can't be read.
    private static func value<Value: Decodable>(_ text: String, _ what: String) throws -> Value {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(Value.self, from: Data(text.utf8))
        } catch {
            throw PersistenceError.corruptData("\(what) can’t be read")
        }
    }

    /// A date read from text.
    private static func date(_ text: String) throws -> Date {
        guard let date = parseFigureDate(text) else { throw PersistenceError.corruptData("invalid date: \(text)") }
        return date
    }
}
