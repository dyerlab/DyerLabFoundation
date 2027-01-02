//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DecorationMatch.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A table lined up with the things in a dataset that one of its columns names.
public struct DecorationMatch: Sendable {

    /// A column's values, by the name of what they are about.
    public enum Values: Sendable {
        /// Numbers.
        case numbers([String: Double])
        /// Text, which includes numbers written with leading zeros, such as codes.
        case text([String: String])
    }

    /// The table.
    public let table: DecorationTable
    /// What its rows are about.
    public let subject: DecorationSubject
    /// The position of the column that names them.
    public let key: Int
    /// The table's rows for each name found.
    let rows: [String: [Int]]
    /// The names in the table that aren't in the dataset.
    let unmatched: [String]

    /// The headings of latitude columns.
    package static let latitudes: Set<String> = ["latitude", "lat", "decimallatitude"]
    /// The headings of longitude columns.
    package static let longitudes: Set<String> = ["longitude", "long", "lon", "lng", "decimallongitude"]

    /// The columns other than the one that names things.
    public var columns: [String] { table.header.indices.filter { $0 != key }.map { table.header[$0] } }

    /// The first column with one of some headings.
    ///
    /// - Parameter headings: The headings, in lower case without spaces or punctuation.
    /// - Returns: The column's name, or `nil`.
    public func column(_ headings: Set<String>) -> String? {
        columns.first { headings.contains(DecorationTable.folded($0)) }
    }

    /// A column's values.
    ///
    /// - Parameter column: Its name.
    /// - Returns: The values, or `nil` if there are none, or rows about the same thing disagree.
    public func values(_ column: String) -> Values? {
        guard let position = table.header.firstIndex(of: column) else { return nil }
        var found: [String: String] = [:]
        for (name, rows) in rows {
            let values = Set(rows.compactMap { table.rows[$0][position] })
            guard values.count < 2 else { return nil }
            found[name] = values.first
        }
        guard !found.isEmpty else { return nil }
        let numbers = found.compactMapValues { text in
            text.wholeMatch(of: /[-+]?0\d+/) == nil ? Double(text).flatMap { $0.isFinite ? $0 : nil } : nil
        }
        return numbers.count == found.count ? .numbers(numbers) : .text(found)
    }

    /// The coordinates, by the name of what they are of.
    ///
    /// - Returns: Latitudes and longitudes; both are empty if the table has neither column.
    /// - Throws: A `RequestProblem` if there is only one of the columns, or they aren't decimal degrees.
    public func coordinates() throws -> (latitudes: [String: Double], longitudes: [String: Double]) {
        let names = (column(Self.latitudes), column(Self.longitudes))
        guard names.0 != nil || names.1 != nil else { return ([:], [:]) }
        guard let latitude = names.0, let longitude = names.1 else {
            throw RequestProblem("The table has only one of latitude and longitude, so nothing was changed.")
        }
        guard case .numbers(let latitudes) = values(latitude), case .numbers(let longitudes) = values(longitude),
              latitudes.values.allSatisfy({ abs($0) <= 90 }), longitudes.values.allSatisfy({ abs($0) <= 180 }) else {
            throw RequestProblem("“\(latitude)” and “\(longitude)” must be decimal degrees, the same in every "
                                 + "row about one of the \(subject.title). Nothing was changed.")
        }
        // Half a position is no position.
        return (latitudes.filter { longitudes[$0.key] != nil }, longitudes.filter { latitudes[$0.key] != nil })
    }

    /// Describes what was done with the table.
    ///
    /// - Parameters:
    ///   - added: The columns used.
    ///   - replaced: Those that had values already.
    ///   - skipped: The columns not used, each with the reason.
    ///   - table: What the things have now, if it is worth showing.
    ///   - notes: Remarks (default none).
    /// - Returns: The report.
    /// - Throws: A `RequestProblem` if nothing was used.
    public func report(added: [String], replaced: [String] = [], skipped: [(column: String, reason: String)] = [],
                       table: ResultTable? = nil, notes: [ResultNote] = []) throws -> ResultDocument {
        let reasons = skipped.map { ResultNote.warning("“\($0.column)” was left out: \($0.reason).") }
        guard !added.isEmpty else {
            throw RequestProblem("The table names \(rows.count.reportText) of the \(subject.title) but has nothing to "
                                 + "add. " + reasons.map(\.text).joined(separator: " "))
        }
        let names = Set(subject.names), missing = names.subtracting(rows.keys).sorted(), extra = Set(unmatched).sorted()
        func list(_ names: [String]) -> String {
            names.prefix(20).joined(separator: ", ") + (names.count > 20 ? " and \(names.count - 20) more" : "")
        }
        let summary = "Matched \(rows.count.reportText) of \(names.count.reportText) \(subject.title) by "
            + "“\(self.table.header[key])”. Added: \(added.joined(separator: ", "))."
        return ResultDocument("Decoration", [.text(summary)] + (table.map { [.table($0)] } ?? []), notes: [
            replaced.isEmpty ? nil : .warning("Replaced the values there were: \(replaced.joined(separator: ", "))."),
            missing.isEmpty ? nil : .result("Not in the table: \(list(missing))."),
            extra.isEmpty ? nil : .result("Only in the table, so not used: \(list(extra))."),
        ].compactMap(\.self) + reasons + notes)
    }
}
