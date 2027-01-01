//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ClosenessCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes closeness centrality for all nodes.
///
/// Closeness centrality measures how close a node is to all other reachable nodes.
/// Computed as the inverse of the average shortest path distance.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector where element i is the closeness centrality of node i
///
/// Nodes with no reachable nodes have centrality 0.
///
/// ## Formula
/// For node i: `C(i) = (# reachable nodes) / (sum of distances to reachable nodes)`
public func ClosenessCentrality(graph: Graph) -> Vector {
    let n = graph.cardinality
    var ret = Vector(repeating: 0.0, count: n)

    for (i, source) in graph.nodes.enumerated() {
        var totalDistance = 0.0
        var reachableCount = 0

        for (j, target) in graph.nodes.enumerated() {
            if i == j { continue }
            if let path = graph.shortestPath(from: source, to: target) {
                totalDistance += path.distance
                reachableCount += 1
            }
        }

        if totalDistance > 0.0 && reachableCount > 0 {
            ret[i] = Double(reachableCount) / totalDistance
        } else {
            ret[i] = 0.0
        }
    }

    return ret
}
