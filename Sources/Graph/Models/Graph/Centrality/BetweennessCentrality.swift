//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BetweennessCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes betweenness centrality for all nodes.
///
/// Betweenness centrality measures how often a node appears on shortest paths
/// between other node pairs. Nodes with high betweenness act as "bridges" in the network.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector of normalized betweenness scores (range: 0 to 1)
///
/// ## Formula
/// For node k: counts how many shortest paths from i to j pass through k,
/// normalized by (n-1)(n-2) where n is the number of nodes.
public func BetweennessCentrality(graph: Graph) -> Vector {
    let n = graph.cardinality
    var ret = Vector(repeating: 0.0, count: n)

    for i in 0..<n {
        for j in 0..<n {
            if i == j { continue }
            guard let path = graph.shortestPath(from: graph.nodes[i], to: graph.nodes[j]) else { continue }

            for (k, node) in graph.nodes.enumerated() {
                if k != i && k != j && path.sequence.contains(where: { $0.id == node.id }) {
                    ret[k] += 1.0
                }
            }
        }
    }

    // Normalize (optional)
    let scale = Double((n - 1) * (n - 2))
    if scale > 0 {
        for i in 0..<n {
            ret[i] /= scale
        }
    }

    return ret
}
