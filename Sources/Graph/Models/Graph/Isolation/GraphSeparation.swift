//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSeparation.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// How populations are separated along the hypothesized axis, for
/// ``IsolationByGraphDistance(graph:separation:permutations:seed:)`` and
/// ``DirectionalIsolationByGraphDistance(graph:separation:gamma:)``.
public enum GraphSeparation {
    /// A position per node (keyed by node name). Separation is `|xⱼ − xᵢ|`; the
    /// ordered pair `(i, j)` is forward when `xⱼ > xᵢ`.
    case positions([String: Double])
    /// An `n × n` spatial (or resistance) distance matrix, in node order or with
    /// node row/column names. `forward` (non-zero = `true`) marks ordered pairs
    /// running in the hypothesized forward direction; it is required by the
    /// directional test and ignored by the cGD test.
    case distances(Matrix, forward: Matrix?)
}
