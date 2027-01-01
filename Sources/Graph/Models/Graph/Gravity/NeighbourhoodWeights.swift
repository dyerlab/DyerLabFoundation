//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NeighbourhoodWeights.swift
//  Graph
//
//  Ports of gstudio's (>= 1.15) genetic-gravity core: `neighbourhood_weights()`,
//  `gravity_edges()`, `source_sink_scores()`, and `dcgd()` (directional
//  conditional genetic distance). One sign convention throughout: higher = more
//  of a source. See `~/Coding/gstudio/R/{neighbourhood_weights,gravity_edges,
//  source_sink_scores,dcgd}.R` and the framework help page in `R/gravity.R`.
//
//  Node i's kernel bandwidth is b_i = gamma * s_i / k_i (strength over degree).
//  gamma = 0.5 (default) is degree-neutral, for inferring direction; gamma = 1
//  is the local mean, for describing connectivity; gamma = Inf is the flat,
//  degree-only kernel (w_{j|i} = 1/k_i).
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The neighbourhood-weight matrix `W[i, j] = w_{j|i}` — population `j`'s weight
/// in `i`'s neighbourhood — a port of gstudio's `neighbourhood_weights()`.
///
/// Each row is a Gaussian kernel over node `i`'s neighbours with bandwidth
/// `bᵢ = γ · sᵢ/kᵢ`, normalised to sum to one (evaluated with the smallest
/// exponent subtracted, so it cannot underflow). Because `bᵢ` scales with the
/// edge weights, rescaling every weight by a constant leaves `W` unchanged.
///
/// - Parameters:
///   - graph: An undirected graph whose edge weights are conditional genetic
///     distances.
///   - gamma: Bandwidth multiplier (default `0.5`, degree-neutral); `1` is the
///     local mean and `.infinity` the flat kernel (`w_{j|i} = 1/kᵢ`).
/// - Returns: A `K × K` matrix in node order with node row/column names, `0`
///   for non-adjacent pairs and `.nan` on the diagonal (rows of connected nodes
///   sum to one), or `nil` if `gamma` is not positive.
public func NeighbourhoodWeights(graph: Graph, gamma: Double = 0.5) -> Matrix? {
    guard !gamma.isNaN, gamma > 0 else { return nil }

    let names = graph.nodes.map { $0.name }
    let K = names.count
    let A = weightedAdjacency(graph)

    let W = Matrix(K, K, 0.0)
    W.rowNames = names
    W.colNames = names

    for i in 0..<K {
        // R: adj <- A > 0; neighbours visited in ascending vertex order.
        let neighbours = (0..<K).filter { A[i][$0] > 0 }
        let k = neighbours.count
        if k > 0 {
            if gamma.isInfinite {
                for j in neighbours { W[i, j] = 1.0 / Double(k) }
            } else {
                let s = A[i].reduce(0, +)                                   // R: rowSums(A)
                let b = gamma * s / Double(k)
                let z = neighbours.map { A[i][$0] * A[i][$0] / (2.0 * b * b) }
                let zMin = z.min() ?? 0.0
                let v = z.map { exp(-($0 - zMin)) }
                let total = v.reduce(0, +)
                for (index, j) in neighbours.enumerated() { W[i, j] = v[index] / total }
            }
        }
        W[i, i] = .nan
    }
    return W
}

/// The neighbourhood weights of one fixed kernel bandwidth for every node — gstudio's
/// `neighbourhood_weights(graph, bandwidth = b)`, an alternative to the local kernel for sensitivity analyses.
///
/// - Parameters:
///   - graph: An undirected graph whose edge weights are conditional genetic distances.
///   - bandwidth: The kernel bandwidth, in the units of the edge weights.
/// - Returns: The weights, laid out as ``NeighbourhoodWeights(graph:gamma:)`` gives them, or `nil` if `bandwidth`
///   isn't finite and positive.
public func NeighbourhoodWeights(graph: Graph, bandwidth: Double) -> Matrix? {
    NeighbourhoodWeights(graph: graph,
                         bandwidths: Dictionary(graph.nodes.map { ($0.name, bandwidth) },
                                                uniquingKeysWith: { a, _ in a }))
}

/// The neighbourhood weights of a kernel bandwidth given for each node — gstudio's
/// `neighbourhood_weights(graph, bandwidth = c(A = ..., B = ...))`.
///
/// - Parameters:
///   - graph: An undirected graph whose edge weights are conditional genetic distances.
///   - bandwidths: Each node's kernel bandwidth, keyed by node name.
/// - Returns: The weights, laid out as ``NeighbourhoodWeights(graph:gamma:)`` gives them, or `nil` if a node has no
///   bandwidth or a connected node's isn't finite and positive.
public func NeighbourhoodWeights(graph: Graph, bandwidths: [String: Double]) -> Matrix? {
    guard let result = GraphAsymmetries(graph: graph, bandwidth: .perNode(bandwidths)) else { return nil }
    return weightMatrix(graph, result.edges.map { ($0.from, $0.to, $0.wAway, $0.wTo) })
}

/// The neighbourhood weights of a kernel whose bandwidth at each node gives a set perplexity — gstudio's
/// `neighbourhood_weights(graph, perplexity = p)`, the weights of
/// ``AsymmetricWeights(graph:perplexity:tolerance:maxIterations:)``.
///
/// - Parameters:
///   - graph: An undirected graph whose edge weights are conditional genetic distances.
///   - perplexity: The target perplexity of every node's kernel.
/// - Returns: The weights, laid out as ``NeighbourhoodWeights(graph:gamma:)`` gives them, or `nil` if `perplexity`
///   isn't finite and positive.
public func NeighbourhoodWeights(graph: Graph, perplexity: Double) -> Matrix? {
    guard perplexity.isFinite, perplexity > 0 else { return nil }
    let weights = AsymmetricWeights(graph: graph, perplexity: perplexity)
    return weightMatrix(graph, weights.map { ($0.from, $0.to, $0.pij, $0.pji) })
}
