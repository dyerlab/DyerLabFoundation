//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkResult.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``SourceSinkScores(graph:gamma:x:weights:)``: per-population scores
/// plus the degree diagnostics gstudio attaches as attributes. Report
/// `degreeShare` with any directional analysis.
public struct SourceSinkResult: Sendable {
    /// One row per node, in node order.
    public let scores: [SourceSinkScore]
    /// `R²` of `Δ` on the degree-only term `Δ⁰` (`degree_share`); `.nan` if
    /// either has no variance.
    public let degreeShare: Double
    /// `cor(S, S⁰)` over connected nodes (`cor_S_S0`); `.nan` if undefined.
    public let corSS0: Double
    /// `cor(S, degree)` over connected nodes (`cor_S_degree`); `.nan` if undefined.
    public let corSDegree: Double
    /// Share of `Σ Δ²` reproduced by `Sᵢ − Sⱼ` (`gradient_share`); `1` on a tree.
    public let gradientShare: Double
    /// The bandwidth multiplier used; `.nan` when the weights were supplied.
    public let gamma: Double
    /// Present only when a covariate `x` was given.
    public let deltaBarDecomposition: DeltaBarDecomposition?
}
