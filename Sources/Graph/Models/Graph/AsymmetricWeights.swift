//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AsymmetricWeights.swift
//  Graph
//
//  Direct ports of gstudio's `asymmetric_weights()` and `asymmetric_popgraph()`
//  — a t-SNE-inspired local embedding that splits each undirected conditional
//  genetic distance into its two directional shares. See
//  `~/Coding/gstudio/R/asymmetric_weights.R` and `asymmetric_popgraph.R`.
//
//  Created by Rodney Dyer on 2026.09.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Estimates asymmetric (directional) edge weights for an undirected population
/// graph — a port of gstudio's `asymmetric_weights()`.
///
/// For each node a per-node Gaussian bandwidth `σ` is found by binary search so
/// the neighbourhood distribution hits `perplexity`; the resulting conditional
/// probabilities partition every edge's weight `cGD` into directional shares
/// `dij`/`dji` with `dij + dji == cGD`, so total graph distance is preserved.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - perplexity: Target perplexity for the per-node bandwidth search (default `4`).
///   - tolerance: Convergence tolerance on the perplexity match (default `1e-5`).
///   - maxIterations: Maximum bandwidth binary-search iterations (default `100`).
/// - Returns: One ``AsymmetricWeight`` per undirected edge, in
///   ``Graph/undirectedEdgeList()`` order.
public func AsymmetricWeights(graph: Graph,
                              perplexity: Double = 4,
                              tolerance: Double = 1e-5,
                              maxIterations: Int = 100) -> [AsymmetricWeight] {

    let names = graph.nodes.map { $0.name }
    let adjacency = graph.undirectedAdjacency()
    let indexOf = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })

    // Directed conditional-probability lookup: prob[i][j] = p_{j|i}.
    var prob: [String: [String: Double]] = [:]
    for name in names {
        let neighbors = adjacency[name] ?? [:]
        guard !neighbors.isEmpty else { continue }

        // Ascending neighbour-index order (igraph's), so the kernel sums are
        // deterministic — Dictionary key order is not stable across instances.
        let neighborNames = neighbors.keys.sorted { (indexOf[$0] ?? 0) < (indexOf[$1] ?? 0) }
        let distances = neighborNames.map { neighbors[$0]! }

        let p: [Double]
        if distances.count == 1 {
            p = [1.0]
        } else {
            let sigma = findSigma(distances: distances,
                                  targetPerplexity: perplexity,
                                  tolerance: tolerance,
                                  maxIterations: maxIterations)
            p = gaussianKernel(distances, sigma: sigma)
        }

        var row: [String: Double] = [:]
        for (index, neighbor) in neighborNames.enumerated() {
            row[neighbor] = p[index]
        }
        prob[name] = row
    }

    return graph.undirectedEdgeList().map { edge -> AsymmetricWeight in
        let cGD = edge.weight
        let pij = prob[edge.from]?[edge.to] ?? 0.0
        let pji = prob[edge.to]?[edge.from] ?? 0.0
        let sum = pij + pji
        let dij = cGD * pij / sum
        let dji = cGD * pji / sum
        return AsymmetricWeight(from: edge.from, to: edge.to,
                                pij: pij, pji: pji, cGD: cGD,
                                dij: dij, dji: dji, delta: dij - dji)
    }
}
