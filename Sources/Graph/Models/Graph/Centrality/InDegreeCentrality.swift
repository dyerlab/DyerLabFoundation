//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  InDegreeCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes in-degree centrality for all nodes.
///
/// In-degree centrality counts the number of incoming edges to each node.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector where element i is the in-degree of node i
public func InDegreeCentrality(graph: Graph) -> Vector {
    var ret = Vector(repeating: 0.0, count: graph.cardinality)
    for edge in graph.edges {
        if let idx = graph.nodes.firstIndex(where: { $0.id == edge.toNode }) {
            ret[idx] += 1.0
        }
    }
    return ret
}
