//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultTable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A table of results, at full precision.
public struct ResultTable: Equatable, Sendable {
    /// The columns, all the same length.
    public var columns: [FigureColumn]
    /// What the table shows.
    public var caption: String
    /// Whether each number is written on its own terms, because a column mixes units (default `false`).
    public var hasMixedUnits = false

    /// The number of rows.
    public var rowCount: Int { columns.first?.values.count ?? 0 }

    /// Creates a table.
    ///
    /// - Parameters:
    ///   - columns: The columns, all the same length.
    ///   - caption: What the table shows (default nothing).
    public init(_ columns: [FigureColumn], caption: String = "") {
        self.columns = columns
        self.caption = caption
    }

    /// Creates a table from a data table.
    ///
    /// - Parameters:
    ///   - table: The table.
    ///   - headers: Names to show for columns that need a better one (default none).
    ///   - order: The columns to show, in order (default all, as they are).
    ///   - caption: What the table shows (default nothing).
    public init(_ table: DataTable, headers: [String: String] = [:], order: [String]? = nil,
                caption: String = "") {
        let columns = table.figureColumns
        let wanted = order.map { names in names.compactMap { name in columns.first { $0.name == name } } } ?? columns
        self.init(wanted.map { column in
            FigureColumn(name: headers[column.name] ?? column.name, role: column.role, values: column.values)
        }, caption: caption)
    }

    /// Some of the rows.
    ///
    /// - Parameter range: The rows wanted; those past the end are ignored.
    /// - Returns: The shorter table.
    public func rows(_ range: Range<Int>) -> ResultTable {
        let range = range.clamped(to: 0..<rowCount)
        var table = ResultTable(columns.map { column in
            var column = column
            column.values = switch column.values {
            case .numbers(let values): .numbers(Array(values[range]))
            case .text(let values): .text(Array(values[range]))
            case .dates(let values): .dates(Array(values[range]))
            }
            return column
        }, caption: caption)
        table.hasMixedUnits = hasMixedUnits
        return table
    }

    /// The table as Markdown.
    ///
    /// Numbers have four decimals, or two significant ones in scientific notation when that would hide them; whole
    /// columns have none.
    ///
    /// - Parameter limit: The most rows to write; a remark says how many are left (default all).
    /// - Returns: A pipe table and its caption.
    public func markdown(limit: Int = .max) -> String {
        let shown = rows(0..<min(limit, rowCount))
        func line(_ cells: [String]) -> String { "| " + cells.joined(separator: " | ") + " |" }
        func escaped(_ text: String) -> String {
            text.replacingOccurrences(of: "|", with: "\\|").replacingOccurrences(of: "\n", with: " ")
        }
        let cells = shown.columns.map { Self.texts($0.values, areAlone: hasMixedUnits).map(escaped) }
        let rule = shown.columns.map { if case .numbers = $0.values { "---:" } else { ":---" } }
        var lines = [line(shown.columns.map { escaped($0.name) }), "|" + rule.joined(separator: "|") + "|"]
        lines += (0..<shown.rowCount).map { row in line(cells.map { $0[row] }) }
        if shown.rowCount < rowCount { lines += ["", "*Rows 1–\(shown.rowCount) of \(rowCount).*"] }
        if !caption.isEmpty { lines += ["", caption] }
        return lines.joined(separator: "\n")
    }

    /// The table as JSON, column by column and at full precision.
    ///
    /// - Parameter limit: The most rows to include; `row_count` always gives the total (default all).
    /// - Returns: An object with `caption`, `row_count` and `columns`.
    public func json(limit: Int = .max) -> JSONValue {
        let shown = rows(0..<min(limit, rowCount))
        return .object([
            "caption": .string(caption), "row_count": .integer(rowCount),
            "columns": .array(shown.columns.map { column in
                let values: [JSONValue] = switch column.values {
                case .numbers(let values): values.map(JSONValue.measured)
                case .text(let values): values.map { $0.map(JSONValue.string) ?? .null }
                case .dates(let values): values.map { $0.map { .string($0.ISO8601Format()) } ?? .null }
                }
                return .object(["name": .string(column.name), "values": .array(values)])
            }),
        ])
    }

    /// Writes a number for reading.
    ///
    /// - Parameter value: The number.
    /// - Returns: Four decimals, or scientific notation below 0.001.
    public static func text(_ value: Double) -> String {
        if value.isNaN { return "" }
        if value.isInfinite { return value > 0 ? "∞" : "−∞" }
        return String(format: value != 0 && abs(value) < 0.001 ? "%.2e" : "%.4f", value)
    }

    /// A column's values for reading. Whole numbers go without decimals if the whole column is whole, or if its values
    /// stand alone.
    private static func texts(_ values: FigureColumn.Values, areAlone: Bool) -> [String] {
        switch values {
        case .text(let values): return values.map { $0 ?? "" }
        case .dates(let values): return values.map { $0?.ISO8601Format() ?? "" }
        case .numbers(let values):
            func isWhole(_ value: Double?) -> Bool {
                value.map { !$0.isFinite || ($0 == $0.rounded() && abs($0) < 1e15) } ?? true
            }
            let areAllWhole = values.allSatisfy(isWhole)
            return values.map { value in
                guard let value else { return "" }
                let isShort = areAllWhole || areAlone && isWhole(value)
                return isShort && value.isFinite ? String(format: "%.0f", value) : text(value)
            }
        }
    }
}
