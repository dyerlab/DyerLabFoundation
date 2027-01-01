//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  scaleRows.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Graph

/// Scales each row `i` of `m` by `weights[i]`.
///
/// - Parameters:
///   - m: The matrix.
///   - weights: A weight for each row.
/// - Returns: The scaled matrix.
func scaleRows(_ m: Matrix, by weights: Vector) -> Matrix {
    let result = Matrix(m.rows, m.cols, 0.0)
    for r in 0..<m.rows {
        for c in 0..<m.cols {
            result[r, c] = m[r, c] * weights[r]
        }
    }
    return result
}
