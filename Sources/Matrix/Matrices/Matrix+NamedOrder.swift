//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Matrix+NamedOrder.swift
//  Matrix
//
//  Reads a square matrix in the order of a list of names, for matrices supplied by a caller.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

extension Matrix {

    /// The values of a square matrix, reordered to match a list of names.
    ///
    /// - Parameter names: The names wanted, in order.
    /// - Returns: Rows by `names` when the row and column names include them all; otherwise the matrix as it stands if
    ///   it has one row and column per name, or `nil`.
    package func values(inOrderOf names: [String]) -> [[Double]]? {
        let rowIndex = Dictionary(rowNames.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let columnIndex = Dictionary(colNames.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let r = names.compactMap { rowIndex[$0] }, c = names.compactMap { columnIndex[$0] }
        if r.count == names.count, c.count == names.count { return r.map { i in c.map { self[i, $0] } } }
        guard rows == names.count, cols == names.count else { return nil }
        return names.indices.map { i in names.indices.map { self[i, $0] } }
    }
}
