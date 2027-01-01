//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  spearmanCorrelation.swift
//  Matrix
//
//  Average ranks and Spearman's rank correlation — R's `rank(ties.method =
//  "average")` and `cor(method = "spearman")`. Added for `Graph`'s
//  `SourceSinkTest` (a port of gstudio's `source_sink_test()`).
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Spearman's rank correlation: the Pearson correlation of the average ranks —
/// R's `cor(x, y, method = "spearman")`.
///
/// - Parameters:
///   - x: The first variable.
///   - y: The second variable, the same length as `x`.
/// - Returns: `ρ ∈ [-1, 1]`, or `.nan` if the vectors differ in length, have
///   fewer than two elements, or either is constant.
public func spearmanCorrelation(_ x: Vector, _ y: Vector) -> Double {
    guard x.count == y.count, x.count > 1 else { return .nan }
    return pearsonCorrelation(averageRanks(x), averageRanks(y))
}
