//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalConditionalGeneticDistance.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// All-pairs directed directional conditional genetic distance — a port of
/// gstudio's `dcgd(graph, output = "matrix")` / `genetic_distance(mode = "dcGD")`.
///
/// Shortest-path distances over ``DirectionalConditionalGeneticDistanceGraph(graph:gamma:)``.
/// The result is asymmetric: `[i, j]` is the distance from `i` to `j`, shorter
/// in the direction of gene flow.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - gamma: Bandwidth multiplier (default `0.5`).
/// - Returns: A `K × K` matrix in node order with node row/column names, `0` on
///   the diagonal and `.infinity` for unreachable pairs, or `nil` if `gamma` is
///   not positive.
public func DirectionalConditionalGeneticDistance(graph: Graph, gamma: Double = 0.5) -> Matrix? {
    guard let arcs = directionalArcs(graph, gamma: gamma) else { return nil }
    let names = graph.nodes.map { $0.name }
    let K = names.count

    var outgoing = [[(to: Int, weight: Double)]](repeating: [], count: K)
    for arc in arcs { outgoing[arc.from].append((arc.to, arc.weight)) }

    let D = Matrix(K, K, Double.infinity)
    D.rowNames = names
    D.colNames = names
    for source in 0..<K {
        // Dijkstra from `source` (K is a handful of populations; O(K²) is fine).
        var distance = [Double](repeating: .infinity, count: K)
        var done = [Bool](repeating: false, count: K)
        distance[source] = 0
        while let u = (0..<K).filter({ !done[$0] && distance[$0].isFinite })
                .min(by: { distance[$0] < distance[$1] }) {
            done[u] = true
            for (v, w) in outgoing[u] where distance[u] + w < distance[v] {
                distance[v] = distance[u] + w
            }
        }
        for target in 0..<K { D[source, target] = distance[target] }
    }
    return D
}
