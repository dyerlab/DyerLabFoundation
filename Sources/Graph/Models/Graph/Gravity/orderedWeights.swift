//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  orderedWeights.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// A supplied weight matrix in node order — gstudio's `.gravity_weights()`.
///
/// - Parameters:
///   - weights: A `K × K` matrix, `W[i, j] = w_{j|i}`, in node order or with node row and column names.
///   - names: The node names, in node order.
/// - Returns: The weights in node order, or `nil` if the matrix isn't square, is unnamed and the wrong size, or its
///   names leave out a node.
func orderedWeights(_ weights: Matrix, names: [String]) -> Matrix? {
    guard weights.rows == weights.cols else { return nil }
    let isNamed = weights.rowNames.count == weights.rows && weights.colNames.count == weights.cols
        && weights.rowNames.allSatisfy { !$0.isEmpty } && weights.colNames.allSatisfy { !$0.isEmpty }
    guard isNamed else { return weights.rows == names.count ? weights : nil }
    let rows = names.compactMap { weights.rowNames.firstIndex(of: $0) }
    let cols = names.compactMap { weights.colNames.firstIndex(of: $0) }
    guard rows.count == names.count, cols.count == names.count else { return nil }
    return weights.submatrix(rows, cols)
}
