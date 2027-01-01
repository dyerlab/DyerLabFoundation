//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  weightedAdjacency.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Dense symmetric weighted adjacency in node order (R's
/// `as_adjacency_matrix(graph, attr = "weight")` for an undirected simple graph).
///
/// - Parameter graph: The graph.
/// - Returns: The weights, by row and column; 0 where there is no edge.
func weightedAdjacency(_ graph: Graph) -> [[Double]] {
    let K = graph.nodes.count
    let indexOf = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })
    var A = [[Double]](repeating: [Double](repeating: 0, count: K), count: K)
    for edge in graph.undirectedEdgeList() {
        guard let i = indexOf[edge.from], let j = indexOf[edge.to] else { continue }
        A[i][j] = edge.weight
        A[j][i] = edge.weight
    }
    return A
}
