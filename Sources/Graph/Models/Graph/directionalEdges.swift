//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  directionalEdges.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The per-edge directional weights `(w_away, w_to, delta)` for an arbitrary
/// bandwidth vector `b` (keyed by node name), in ``Graph/undirectedEdgeList()``
/// order.
///
/// This is the kernel-normalisation + per-edge lookup shared by
/// ``GraphAsymmetries(graph:bandwidth:scale:)`` and
/// ``NeighbourhoodWeights(graph:bandwidth:)``.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - b: Kernel bandwidth per node name.
///   - adjacency: A precomputed ``Graph/undirectedAdjacency()``, to skip rebuilding it.
///   - flat: Use the flat kernel instead of the bandwidth-scaled one.
/// - Returns: One directional edge per undirected edge.
func directionalEdges(of graph: Graph,
                      bandwidth b: [String: Double],
                      adjacency: [String: [String: Double]]? = nil,
                      flat: Bool = false) -> [DirectionalEdge] {
    let adjacency = adjacency ?? graph.undirectedAdjacency()

    // Neighbours are visited in ascending node-index order and the kernel's
    // normalising sum is accumulated in that same order, so the result is
    // bit-identical to R (whose `neighbors()` returns ascending vertex ids and
    // whose `sum(k)` folds left to right).
    let indexOf = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })

    var kernel: [String: [String: Double]] = [:]
    for (name, neighbors) in adjacency {
        guard !neighbors.isEmpty, let bw = b[name] else { continue }
        if flat {
            let share = 1.0 / Double(neighbors.count)
            kernel[name] = neighbors.mapValues { _ in share }
            continue
        }
        let bandwidthSquared = bw * bw
        let ordered = neighbors.sorted { (indexOf[$0.key] ?? 0) < (indexOf[$1.key] ?? 0) }
        let z = ordered.map { ($0.value * $0.value) / (2.0 * bandwidthSquared) }
        var k = z.map { exp(-$0) }
        var total = k.reduce(0, +)

        // R falls back to log-sum-exp (minimum exponent subtracted) only when the
        // plain kernel underflows, so ordinary results stay bit-identical.
        let zMin = z.min() ?? 0.0
        let underflow = !total.isFinite || total <= 0
            || zip(z, k).contains { $0.0 == zMin && $0.1 == 0 }
        if underflow {
            k = z.map { exp(-($0 - zMin)) }
            total = k.reduce(0, +)
        }
        kernel[name] = Dictionary(uniqueKeysWithValues: zip(ordered, k).map { ($0.0.key, $0.1 / total) })
    }

    return graph.undirectedEdgeList().map { edge -> DirectionalEdge in
        let wAway = kernel[edge.from]?[edge.to] ?? 0.0
        let wTo = kernel[edge.to]?[edge.from] ?? 0.0
        return DirectionalEdge(from: edge.from, to: edge.to, wAway: wAway, wTo: wTo, delta: wAway - wTo)
    }
}
