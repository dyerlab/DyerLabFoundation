//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSnapshot+Betweenness.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph

extension GraphSnapshot {

    /// The share of shortest paths between other nodes that pass through each node, undirected, as igraph's
    /// `betweenness(normalized = TRUE)`.
    ///
    /// Where several paths tie for shortest, each counts for its share of them (Brandes 2001), so the result doesn't
    /// depend on which one a search happens to find.
    ///
    /// - Returns: A value from 0 to 1 per node, in node order; zeros for fewer than three nodes.
    package func normalizedBetweenness() -> [Double] {
        let graph = makeSymmetricGraph(), n = nodes.count
        guard n > 2 else { return Array(repeating: 0, count: n) }
        let distances = graph.weightedDistanceMatrix()
        let position = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.id, $0) })
        var neighbors = Array(repeating: [(node: Int, weight: Double)](), count: n)
        for edge in graph.edges {
            if let from = position[edge.fromNode], let to = position[edge.toNode], from != to {
                neighbors[from].append((to, edge.weight))
            }
        }
        var result = Array(repeating: 0.0, count: n)
        for source in 0..<n {
            let reached = (0..<n).filter { distances[source, $0].isFinite }
                .sorted { distances[source, $0] < distances[source, $1] }
            var paths = Array(repeating: 0.0, count: n), share = Array(repeating: 0.0, count: n)
            var previous = Array(repeating: [Int](), count: n)
            paths[source] = 1
            for node in reached where node != source {
                let length = distances[source, node]
                previous[node] = neighbors[node].filter {
                    abs(distances[source, $0.node] + $0.weight - length) <= 1e-10 * max(1, length)
                }.map(\.node)
                paths[node] = previous[node].reduce(0) { $0 + paths[$1] }
            }
            for node in reached.reversed() where node != source {
                for before in previous[node] {
                    share[before] += paths[before] / paths[node] * (1 + share[node])
                }
                result[node] += share[node]
            }
        }
        return result.map { $0 / Double((n - 1) * (n - 2)) }
    }
}
