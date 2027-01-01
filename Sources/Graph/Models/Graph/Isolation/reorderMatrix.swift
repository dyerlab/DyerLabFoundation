//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  reorderMatrix.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// `matrix` in `names` order: as-is if unnamed, otherwise indexed by its
/// row/column names (R's `X[nodes, nodes]`). `nil` if the size or names don't fit.
///
/// - Parameters:
///   - matrix: The matrix, square.
///   - names: The names, in the order wanted.
/// - Returns: The matrix in that order, or `nil`.
func reorderMatrix(_ matrix: Matrix, to names: [String]) -> Matrix? {
    let n = names.count
    guard matrix.rows == n, matrix.cols == n else { return nil }
    // An unnamed Matrix carries empty-string names.
    guard matrix.rowNames.allSatisfy({ !$0.isEmpty }), matrix.colNames.allSatisfy({ !$0.isEmpty }) else {
        return matrix
    }
    let rows = names.compactMap { matrix.rowNames.firstIndex(of: $0) }
    let cols = names.compactMap { matrix.colNames.firstIndex(of: $0) }
    guard rows.count == n, cols.count == n else { return nil }
    return matrix.submatrix(rows, cols)
}
