//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphAsymmetries.swift
//  Graph
//
//  A direct port of gstudio's `graph_asymmetries()` — directional introgression
//  pressures and a per-edge asymmetry index for a weighted population graph,
//  from a local Gaussian kernel over each node's neighbourhood.
//  See `~/Coding/gstudio/R/graph_asymmetries.R`. Not public, as gstudio 1.17 no
//  longer exports it: `GravityEdges` gives the same weights and asymmetries, and
//  this remains for a fixed or per-node bandwidth in `NeighbourhoodWeights`.
//
//  Created by Rodney Dyer on 2026.09.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes directional introgression pressures and an asymmetry index for
/// every edge of an undirected, weighted graph — a port of gstudio's
/// `graph_asymmetries()`.
///
/// For each node `i` a local bandwidth `bᵢ` is the mean weight of its incident
/// edges (`strength / degree`). A Gaussian kernel over `i`'s neighbourhood,
/// normalised to sum to one, gives the conditional probability `w_{i→j}` for
/// each neighbour `j`. The per-edge asymmetry index is
/// `Δᵢⱼ = w_{i→j} − w_{j→i}`.
///
/// - Parameters:
///   - graph: An undirected, weighted graph. Parallel/`symmetric` edge pairs
///     are collapsed to a single undirected edge.
///   - bandwidth: How to set each node's kernel bandwidth (default `.local`).
///   - scale: A positive multiplier applied to every node's bandwidth
///     (default `1`), for bandwidth-sensitivity analysis — gstudio's `scale`, or
///     its alias `gamma` (`bᵢ = γ · sᵢ/kᵢ`). `.infinity` gives the flat kernel
///     (every neighbourhood weight `1/kᵢ`), at which `Δ` depends on degree alone.
/// - Returns: A ``GraphAsymmetryResult``, or `nil` if `scale` is not positive,
///   a `.perNode` map omits a node, or (for a finite `scale`) any *connected*
///   node's bandwidth is not finite and positive — matching gstudio, where
///   `graph_asymmetries()` stops on such input. Isolated nodes are allowed;
///   their bandwidth is reported as `.nan` and they contribute no edges.
func GraphAsymmetries(graph: Graph,
                      bandwidth: GraphBandwidth = .local,
                      scale: Double = 1.0) -> GraphAsymmetryResult? {

    guard !scale.isNaN, scale > 0 else { return nil }
    let flat = scale.isInfinite

    let names = graph.nodes.map { $0.name }
    let adjacency = graph.undirectedAdjacency()
    let indexOf = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })

    var b: [String: Double] = [:]
    for name in names {
        let degree = adjacency[name]?.count ?? 0
        let base: Double
        switch bandwidth {
        case .local:
            // R: ifelse(deg > 0, strength / deg, NA). Summed in ascending
            // neighbour-index order: Dictionary iteration order is not stable
            // across instances, and a reordered sum can differ in the last ULP.
            let strength = (adjacency[name] ?? [:])
                .sorted { (indexOf[$0.key] ?? 0) < (indexOf[$1.key] ?? 0) }
                .reduce(0.0) { $0 + $1.value }
            base = degree > 0 ? strength / Double(degree) : .nan
        case .fixed(let value):
            base = value
        case .perNode(let map):
            guard let value = map[name] else { return nil }
            base = value
        }
        let value = base * scale
        if !flat && degree > 0 && !(value.isFinite && value > 0) { return nil }
        b[name] = value
    }

    return GraphAsymmetryResult(bandwidth: b,
                                edges: directionalEdges(of: graph, bandwidth: b, adjacency: adjacency,
                                                        flat: flat))
}
