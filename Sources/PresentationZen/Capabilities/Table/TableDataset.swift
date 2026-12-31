//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TableDataset.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Named columns of numbers and text, as a dataset.
public struct TableDataset: CapabilityDataset, Equatable {
    /// A table.
    public static let kind: DatasetKind = .table

    /// The columns, all the same length.
    public let columns: [FigureColumn]

    /// The number of rows.
    public var rowCount: Int { columns.first?.values.count ?? 0 }

    /// Creates a dataset.
    ///
    /// - Parameter columns: The columns.
    /// - Returns: `nil` if there are none, their names repeat or their lengths differ.
    public init?(_ columns: [FigureColumn]) {
        guard !columns.isEmpty, Set(columns.map(\.name)).count == columns.count,
              Set(columns.map(\.values.count)).count == 1 else { return nil }
        self.columns = columns
    }

    /// Creates a dataset from a square matrix, with a first column of row names.
    ///
    /// - Parameters:
    ///   - names: The rows' and columns' names, in order.
    ///   - values: The matrix, row by row.
    /// - Returns: `nil` if the names repeat or don't match the matrix.
    public init?(names: [String], square values: [[Double]]) {
        guard values.count == names.count, values.allSatisfy({ $0.count == names.count }) else { return nil }
        self.init([FigureColumn(name: "unit", role: .label, values: .text(names))] + names.indices.map { j in
            FigureColumn(name: names[j], values: .numbers(values.map { $0[j] }))
        })
    }

    /// How many rows and columns it has, and the columns' names.
    public var profile: DatasetProfile {
        let numeric = columns.filter { if case .numbers = $0.values { true } else { false } }.map(\.name)
        return DatasetProfile(kind: .table,
                              counts: [.rows: rowCount, .columns: columns.count, .numericColumns: numeric.count],
                              names: [.columns: columns.map(\.name), .numericColumns: numeric])
    }

    /// A column's numbers.
    ///
    /// - Parameter name: The column.
    /// - Returns: One value per row, `nil` where missing; all `nil` if the column isn't numeric.
    public func numbers(_ name: String) -> [Double?] {
        if case .numbers(let values) = columns.first(where: { $0.name == name })?.values {
            return values.map { $0.flatMap { $0.isNaN ? nil : $0 } }
        }
        return Array(repeating: nil, count: rowCount)
    }

    /// The names of the rows: the first text column when its values are all different, otherwise row numbers.
    public var rowNames: [String] {
        for case .text(let values) in columns.map(\.values) {
            let names = values.compactMap(\.self)
            if names.count == rowCount, Set(names).count == rowCount { return names }
        }
        return (0..<rowCount).map { String($0 + 1) }
    }

    /// The rows with a finite number in every one of some columns.
    ///
    /// - Parameter names: The columns.
    /// - Returns: The rows' positions, and a matrix with a row for each.
    public func completeRows(of names: [String]) -> (rows: [Int], matrix: Matrix) {
        let values = names.map(numbers)
        let rows = (0..<rowCount).filter { row in values.allSatisfy { $0[row]?.isFinite ?? false } }
        let matrix = Matrix(rows.count, names.count, 0.0)
        for (i, row) in rows.enumerated() {
            for j in names.indices { matrix[i, j] = values[j][row]! }
        }
        return (rows, matrix)
    }

    /// The table as a square matrix, if it is one: as many numeric columns as rows, in the same order as any row
    /// names.
    ///
    /// - Returns: The names and values, or `nil` if it isn't square or the names disagree. Missing values are NaN.
    public func squareMatrix() -> (names: [String], values: [[Double]])? {
        let names = profile.names[.numericColumns] ?? []
        guard names.count == rowCount else { return nil }
        let rows = rowNames
        if rows != (1...max(1, rowCount)).map(String.init), rows != names { return nil }
        let values = names.map(numbers)
        return (names, (0..<rowCount).map { i in names.indices.map { j in values[j][i] ?? .nan } })
    }
}
