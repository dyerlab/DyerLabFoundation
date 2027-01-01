//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IsolationByGraphDistanceResult.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``IsolationByGraphDistance(graph:separation:permutations:seed:)``
/// — the fields of gstudio's `ibgd(mode = "cgd")` `htest`.
public struct IsolationByGraphDistanceResult: Sendable, Equatable {
    /// Pearson `r` between cGD and separation over connected population pairs.
    public let statistic: Double
    /// One-sided Mantel p-value `(1 + #{r_null ≥ r_obs}) / (1 + B)`.
    public let pValue: Double
    /// Number of unordered population pairs used.
    public let pairs: Int
    /// Number of Mantel permutations.
    public let permutations: Int
    /// `r²`.
    public let r2: Double
    /// Least-squares slope of cGD on separation.
    public let slope: Double
}
