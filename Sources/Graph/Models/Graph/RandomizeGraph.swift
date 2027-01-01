//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RandomizeGraph.swift
//  Graph
//
//  A port of gstudio's `randomize_graph()` — an edge-randomised copy of a
//  graph, either fully (`.full`) or preserving the degree sequence (`.degree`).
//  Uses ``RMersenneTwister``. `.full` reproduces R's
//  `set.seed(seed); randomize_graph(graph, "full")` exactly; `.degree` is a
//  functional (not RNG-exact) port of gstudio >= 1.15's
//  `igraph::rewire(keeping_degseq())` edge-swap chain.
//  See `~/Coding/gstudio/R/randomize_graph.R`.
//
//  Created by Rodney Dyer on 2026.09.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Returns an edge-randomised copy of `graph` — a port of gstudio's
/// `randomize_graph()`.
///
/// With the same `seed` and input graph, `.full` reproduces R's
/// `set.seed(seed); randomize_graph(graph, mode = "full")` exactly, because the
/// sampling runs through `RMersenneTwister`. `.degree` follows the same
/// edge-swap chain as gstudio's `igraph::rewire(keeping_degseq())` but does not
/// reproduce igraph's individual random draws.
///
/// - Parameters:
///   - graph: The graph to randomise. Node order is significant for `.full` — it
///     fixes the adjacency-matrix order R's sampling consumes.
///   - mode: `.degree` (default, preserves the degree sequence) or `.full`.
///   - seed: The RNG seed, equivalent to R's `set.seed(seed)`.
/// - Returns: The randomised graph. (Optional for source compatibility; neither
///   mode currently fails.)
public func RandomizeGraph(graph: Graph,
                           mode: GraphRandomization = .degree,
                           seed: Int) -> Graph? {
    var rng = RMersenneTwister(seed: seed)
    return graph.randomized(mode, using: &rng)
}
