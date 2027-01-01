//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkScore.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// One population's row of ``SourceSinkScores(graph:gamma:x:weights:)`` — mirrors a
/// row of gstudio's `source_sink_scores()` table.
public struct SourceSinkScore: Sendable, Equatable {
    /// The population (node name).
    public let stratum: String
    /// Source-sink score `S`: the least-squares solution of `Sᵢ − Sⱼ ≈ Δ_{i→j}`
    /// over all edges, centred within the node's connected component. Higher =
    /// more of a source; `0` for an isolated node.
    public let s: Double
    /// Gravity `gᵢ = Σⱼ w_{i|j}`: the node's total weight across its
    /// neighbours' neighbourhoods.
    public let gravity: Double
    /// Source-sink balance `gᵢ − 1 = Σⱼ Δ_{i→j}`.
    public let balance: Double
    /// Degree `kᵢ`.
    public let degree: Int
    /// Connected-component id (1-based, numbered in node order, as igraph's
    /// `components()$membership`).
    public let component: Int
    /// Degree-only score `S⁰ = −1/k`, centred within the component; `.nan` for
    /// an isolated node.
    public let s0: Double
    /// Orientation imbalance: edges on which the node is upstream minus edges on
    /// which it is downstream. `nil` when no covariate `x` was given.
    public let n: Double?
}
