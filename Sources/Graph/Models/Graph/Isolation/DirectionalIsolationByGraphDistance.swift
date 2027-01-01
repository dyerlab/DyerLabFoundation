//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalIsolationByGraphDistance.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Directional isolation by graph distance — a port of gstudio's
/// `ibgd(mode = "dcGD")`.
///
/// All-pairs directed dcGD (``DirectionalConditionalGeneticDistance(graph:gamma:)``) is
/// regressed on separation with separate forward and reverse slopes,
/// `dcGDᵢⱼ ~ dᵢⱼ + dᵢⱼ·rᵢⱼ` (`rᵢⱼ = 1` for reverse pairs), and its adjusted `R²`
/// compared with the `R²` of cGD on separation. Deterministic.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - separation: Positions, or a distance matrix *with* `forward`.
///   - gamma: Bandwidth multiplier for dcGD (default `0.5`).
/// - Returns: The comparison, or `nil` if the separation does not cover every
///   node, a distance matrix lacks `forward`, `gamma` is invalid, or the
///   regression is singular or has too few pairs.
public func DirectionalIsolationByGraphDistance(graph: Graph,
                                                separation: GraphSeparation,
                                                gamma: Double = 0.5) -> DirectionalIsolationByGraphDistanceResult? {
    DirectionalIsolationByGraphDistanceAnalysis(graph: graph, separation: separation, gamma: gamma)?
        .run(options: AnalysisOptions(iterations: 0))?
        .result
}
