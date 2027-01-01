//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkTestResult.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``SourceSinkTest(graph:x:gamma:permutations:null:interior:edgeMargin:returnNull:weights:seed:)``
/// — the fields of gstudio's `source_sink_test` `htest`.
public struct SourceSinkTestResult: Sendable {
    /// Observed Spearman `r(S, x)` over the tested nodes (`statistic`).
    /// Negative means sources at low values of `x`.
    public let statistic: Double
    /// Two-sided p-value `(1 + #{|r_null| ≥ |r_obs|}) / (1 + B)`; `.nan` without null replicates (`permutations: 0`).
    public let pValue: Double
    /// Number of nodes in the test (`parameter["nodes"]`).
    public let nodes: Int
    /// Number of null replicates (`parameter["nperm"]`).
    public let permutations: Int
    /// The degree share of `Δ` (`estimate`); report it with the test.
    public let degreeShare: Double
    /// The bandwidth multiplier used; `.nan` when the weights were supplied.
    public let gamma: Double
    /// The source-sink scores the test was computed from.
    public let scores: SourceSinkResult
    /// The null distribution of `r`, when requested with `returnNull: true`.
    public let nullDistribution: [Double]?
}
