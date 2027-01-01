//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IsolationByGraphDistance.swift
//  Graph
//
//  A port of gstudio's `ibgd()` (>= 1.15), split by mode because the two return
//  different kinds of result:
//    - IsolationByGraphDistance            <- ibgd(mode = "cgd"): cGD vs
//      separation, Mantel permutation test.
//    - DirectionalIsolationByGraphDistance <- ibgd(mode = "dcGD"): does a
//      directed dcGD model with forward/reverse slopes fit better than cGD?
//  See `~/Coding/gstudio/R/ibgd.R`.
//
//  Created by Rodney Dyer on 2026.10.07.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Isolation by graph distance (IBGD) — a port of gstudio's
/// `ibgd(mode = "cgd")`.
///
/// All-pairs conditional genetic distance (shortest-path distance over edge
/// weights) is correlated with separation over each unordered pair of connected
/// populations, and tested with a Mantel permutation test that permutes
/// populations' positions. With the same `seed` the permutations match R's
/// `set.seed(seed); ibgd(graph, ...)`.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - separation: Positions or a distance matrix.
///   - permutations: Number of Mantel permutations (default `999`).
///   - seed: RNG seed, equivalent to R's `set.seed(seed)`.
/// - Returns: The test, or `nil` if the separation does not cover every node
///   or fewer than three pairs are connected.
public func IsolationByGraphDistance(graph: Graph,
                                     separation: GraphSeparation,
                                     permutations: Int = 999,
                                     seed: Int) -> IsolationByGraphDistanceResult? {
    guard let analysis = IsolationByGraphDistanceAnalysis(graph: graph, separation: separation),
          let outcome = analysis.run(options: AnalysisOptions(iterations: permutations,
                                                              seed: UInt64(truncatingIfNeeded: seed))),
          let slope = outcome.mantel.line?.slope else { return nil }
    return IsolationByGraphDistanceResult(statistic: outcome.statistic,
                                          pValue: outcome.pValue ?? 1,
                                          pairs: outcome.mantel.pairCount, permutations: permutations,
                                          r2: outcome.statistic * outcome.statistic,
                                          slope: slope)
}
