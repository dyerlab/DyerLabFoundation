//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutDegreeCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes out-degree centrality for all nodes.
///
/// Out-degree centrality counts the number of outgoing edges from each node.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector where element i is the out-degree of node i
///
/// ## Example
/// ```swift
/// let g = Graph.smallGraph
/// let outDegree = OutDegreeCentrality(graph: g)
/// print("Node 0 has \(outDegree[0]) outgoing edges")
/// ```
public func OutDegreeCentrality(graph: Graph) -> Vector {
    var ret = Vector(repeating: 0.0, count: graph.cardinality)
    for edge in graph.edges {
        if let idx = graph.nodes.firstIndex(where: { $0.id == edge.fromNode }) {
            ret[idx] += 1.0
        }
    }
    return ret
}
