//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GravityEdges.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Per-edge neighbourhood weights and gravity asymmetry — a port of gstudio's
/// `gravity_edges()`.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - gamma: Bandwidth multiplier (default `0.5`); see
///     ``NeighbourhoodWeights(graph:gamma:)``.
///   - x: Optional covariate keyed by node name (e.g. position along a
///     hypothesized axis of flow). When given, each edge is oriented from the
///     lower to the higher value of `x`.
///   - weights: Optional `K × K` weights to use in place of the kernel at `gamma`, `W[i, j] = w_{j|i}`, in node
///     order or with node row and column names; e.g. from ``NeighbourhoodWeights(graph:bandwidth:)``.
/// - Returns: One ``GravityEdge`` per undirected edge in
///   ``Graph/undirectedEdgeList()`` order, or `nil` if `gamma` is not positive,
///   `x` omits a node or `weights` doesn't cover the nodes.
public func GravityEdges(graph: Graph, gamma: Double = 0.5, x: [String: Double]? = nil,
                         weights: Matrix? = nil) -> [GravityEdge]? {
    let kernel = if let weights { orderedWeights(weights, names: graph.nodes.map { $0.name }) } else {
        NeighbourhoodWeights(graph: graph, gamma: gamma)
    }
    guard let W = kernel else { return nil }
    if let x, !graph.nodes.allSatisfy({ x[$0.name] != nil }) { return nil }

    let indexOf = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })
    let adjacency = graph.undirectedAdjacency()

    return graph.undirectedEdgeList().map { edge -> GravityEdge in
        var (from, to) = (edge.from, edge.to)
        if let x, x[from]! > x[to]! { swap(&from, &to) }               // R: flip <- x[from] > x[to]
        let f = indexOf[from]!, t = indexOf[to]!
        let wFrom = W[t, f]                                             // from's weight in to's neighbourhood
        let wTo = W[f, t]                                               // to's weight in from's neighbourhood
        let kFrom = Double(adjacency[from]?.count ?? 0)
        let kTo = Double(adjacency[to]?.count ?? 0)
        return GravityEdge(from: from, to: to, weight: edge.weight,
                           wFrom: wFrom, wTo: wTo, delta: wFrom - wTo,
                           delta0: 1.0 / kTo - 1.0 / kFrom)
    }
}
