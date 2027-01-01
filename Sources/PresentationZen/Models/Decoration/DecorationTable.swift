//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DecorationTable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A table of facts about things a dataset names, read from a CSV without guessing types, so `007` stays `007`.
public struct DecorationTable: Sendable {
    /// The columns' names.
    public let header: [String]
    /// The rows, each as long as the header. Blank cells and `NA` are `nil`.
    public let rows: [[String?]]

    /// Reads a CSV with a header.
    ///
    /// - Parameter csv: The text.
    /// - Returns: `nil` unless there are at least two columns with different names, and a row.
    public init?(csv: String) {
        let cells = Self.cells(in: csv.hasPrefix("\u{FEFF}") ? String(csv.dropFirst()) : csv)
        guard let header = cells.first else { return nil }
        self.init(header: header, rows: cells.dropFirst().map { $0.map(Optional.some) })
    }

    /// Creates a table.
    ///
    /// - Parameters:
    ///   - header: The columns' names.
    ///   - rows: The rows; a short one is filled with `nil`.
    /// - Returns: `nil` unless there are at least two columns with different names, and a row.
    public init?(header: [String], rows: [[String?]]) {
        guard header.count > 1, Set(header).count == header.count, !rows.isEmpty else { return nil }
        self.header = header
        self.rows = rows.map { row in
            header.indices.map { index in
                guard index < row.count, let value = row[index],
                      !["", "NA", "N/A", "NaN", "NULL"].contains(value) else { return nil }
                return value
            }
        }
    }

    /// Splits a CSV into trimmed cells, leaving out blank lines. Quoted cells may hold commas and line breaks.
    private static func cells(in csv: String) -> [[String]] {
        var rows: [[String]] = [], row: [String] = [], cell = "", isQuoted = false
        func trimmed() -> String { cell.trimmingCharacters(in: .whitespaces) }
        var characters = csv.makeIterator(), next = characters.next()
        while let character = next {
            next = characters.next()
            switch character {
            case "\"" where isQuoted && next == "\"":
                cell.append(character)
                next = characters.next()
            case "\"": isQuoted.toggle()
            case "," where !isQuoted:
                row.append(trimmed())
                cell = ""
            case _ where character.isNewline && !isQuoted:
                rows.append(row + [trimmed()])
                (row, cell) = ([], "")
            default: cell.append(character)
            }
        }
        rows.append(row + [trimmed()])
        return rows.filter { $0.contains { !$0.isEmpty } }
    }

    // MARK: - Matching

    /// Finds the column that names a dataset's things, and which things.
    ///
    /// A column whose header says what it names counts double, so a column of whole numbers isn't taken for ids.
    ///
    /// - Parameter subjects: The kinds of thing the dataset names, the likeliest first.
    /// - Returns: The best match, or `nil` if no column has any of the names.
    public func match(_ subjects: [DecorationSubject]) -> DecorationMatch? {
        var best: (match: DecorationMatch, score: Int)?
        for subject in subjects {
            // Names are compared as written, then without regard to case, spaces and punctuation if that is clear.
            let exact = Set(subject.names)
            let folded = Dictionary(grouping: exact, by: Self.folded).compactMapValues { $0.count == 1 ? $0[0] : nil }
            for column in header.indices {
                var found: [String: [Int]] = [:], unmatched: [String] = []
                for (index, row) in rows.enumerated() {
                    guard let value = row[column] else { continue }
                    if let name = exact.contains(value) ? value : folded[Self.folded(value)] {
                        found[name, default: []].append(index)
                    } else {
                        unmatched.append(value)
                    }
                }
                let score = found.count * (subject.headings.contains(Self.folded(header[column])) ? 2 : 1)
                if score > best?.score ?? 0 {
                    best = (DecorationMatch(table: self, subject: subject, key: column, rows: found,
                                            unmatched: unmatched), score)
                }
            }
        }
        return best?.match
    }

    /// A name without case, spaces or punctuation.
    ///
    /// - Parameter name: The name.
    /// - Returns: Its letters and digits alone, in one case and without accents.
    static func folded(_ name: String) -> String {
        String(name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber })
    }
}
