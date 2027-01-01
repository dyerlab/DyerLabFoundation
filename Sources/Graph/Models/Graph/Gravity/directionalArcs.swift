//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  directionalArcs.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The directional arcs (node indices) of `dcgd()`: forward arcs for every edge
/// in ``Graph/undirectedEdgeList()`` order, then the reverse arcs.
///
/// - Parameters:
///   - graph: The graph.
///   - gamma: The bandwidth multiplier, γ.
/// - Returns: The arcs, or `nil` if the graph has no neighborhood weights.
func directionalArcs(_ graph: Graph, gamma: Double) -> [(from: Int, to: Int, weight: Double)]? {
    guard let W = NeighbourhoodWeights(graph: graph, gamma: gamma) else { return nil }
    let indexOf = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })
    let edges = graph.undirectedEdgeList()

    var forward: [(Int, Int, Double)] = []
    var reverse: [(Int, Int, Double)] = []
    for edge in edges {
        let u = indexOf[edge.from]!, v = indexOf[edge.to]!
        let wa = W[u, v], wt = W[v, u]                                  // w_{v|u}, w_{u|v}
        let fraction = wa + wt > 0 ? wa / (wa + wt) : 0.5
        forward.append((u, v, edge.weight * fraction))
        reverse.append((v, u, edge.weight * (1.0 - fraction)))
    }
    return (forward + reverse).map { (from: $0.0, to: $0.1, weight: $0.2) }
}
