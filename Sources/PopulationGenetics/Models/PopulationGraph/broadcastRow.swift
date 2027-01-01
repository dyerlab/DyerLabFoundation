//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  broadcastRow.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Graph

/// A matrix with `rows` copies of `v` as every row.
///
/// - Parameters:
///   - v: The row.
///   - rows: How many copies to make.
/// - Returns: The matrix.
func broadcastRow(_ v: Vector, rows: Int) -> Matrix {
    let result = Matrix(rows, v.count, 0.0)
    for r in 0..<rows {
        for c in 0..<v.count {
            result[r, c] = v[c]
        }
    }
    return result
}
