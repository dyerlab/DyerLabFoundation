//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkScores.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Gravity, source-sink balance, and source-sink score for every population —
/// a port of gstudio's `source_sink_scores()`.
///
/// `S` is the least-squares solution of `Sᵢ − Sⱼ ≈ Δ_{i→j}` over all edges
/// (the Moore-Penrose solution of the graph Laplacian system `L S = balance`,
/// via `MoorePenroseInverse(_:tol:)`, as R's `MASS::ginv`), centred within
/// each connected component.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - gamma: Bandwidth multiplier (default `0.5`); see
///     ``NeighbourhoodWeights(graph:gamma:)``.
///   - x: Optional covariate keyed by node name. When given, edges are oriented
///     by `x` and each node's orientation imbalance `n` and the
///     ``DeltaBarDecomposition`` are returned.
///   - weights: Optional weights to use in place of the kernel at `gamma`; see
///     ``GravityEdges(graph:gamma:x:weights:)``.
/// - Returns: The scores and diagnostics, or `nil` if `gamma` is not positive,
///   `x` omits a node or `weights` doesn't cover the nodes.
public func SourceSinkScores(graph: Graph, gamma: Double = 0.5, x: [String: Double]? = nil,
                             weights: Matrix? = nil) -> SourceSinkResult? {
    guard let edges = GravityEdges(graph: graph, gamma: gamma, x: x, weights: weights) else { return nil }

    let names = graph.nodes.map { $0.name }
    let K = names.count
    let indexOf = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
    let fromIndex = edges.map { indexOf[$0.from]! }
    let toIndex = edges.map { indexOf[$0.to]! }

    // Incidence B (+1 at from, −1 at to). balance = Bᵀ Δ; gravity sums w_from
    // by `from` then w_to by `to` (R's tapply over c(w_from, w_to)).
    var balance = [Double](repeating: 0, count: K)
    var gravity = [Double](repeating: 0, count: K)
    var orientation = [Double](repeating: 0, count: K)
    var laplacian = [[Double]](repeating: [Double](repeating: 0, count: K), count: K)
    for (e, edge) in edges.enumerated() {
        let f = fromIndex[e], t = toIndex[e]
        balance[f] += edge.delta
        balance[t] -= edge.delta
        orientation[f] += 1
        orientation[t] -= 1
        laplacian[f][f] += 1; laplacian[t][t] += 1                      // L = BᵀB
        laplacian[f][t] -= 1; laplacian[t][f] -= 1
    }
    for (e, edge) in edges.enumerated() { gravity[fromIndex[e]] += edge.wFrom }
    for (e, edge) in edges.enumerated() { gravity[toIndex[e]] += edge.wTo }
    let degree = (0..<K).map { Int(laplacian[$0][$0]) }

    let component = graph.componentMembership()

    // S: per component, ginv(L[m, m]) %*% balance[m], then centred.
    var S = [Double](repeating: 0, count: K)
    for c in Set(component) {
        let members = (0..<K).filter { component[$0] == c }
        guard members.count > 1 else { continue }
        let Lm = Matrix(members.count, members.count, 0.0)
        for (r, i) in members.enumerated() {
            for (col, j) in members.enumerated() { Lm[r, col] = laplacian[i][j] }
        }
        let Linv = MoorePenroseInverse(Lm)
        var v = [Double](repeating: 0, count: members.count)
        for r in 0..<members.count {
            var acc = 0.0
            for (col, j) in members.enumerated() { acc += Linv[r, col] * balance[j] }
            v[r] = acc
        }
        let mean = v.reduce(0, +) / Double(v.count)
        for (r, i) in members.enumerated() { S[i] = v[r] - mean }
    }

    // S0 = −1/k (NA for isolates), centred within component ignoring NA.
    var S0 = degree.map { $0 > 0 ? -1.0 / Double($0) : Double.nan }
    var componentMean: [Int: Double] = [:]
    for c in Set(component) {
        let values = (0..<K).filter { component[$0] == c && !S0[$0].isNaN }.map { S0[$0] }
        componentMean[c] = values.isEmpty ? .nan : values.reduce(0, +) / Double(values.count)
    }
    for i in 0..<K { S0[i] -= componentMean[component[i]]! }

    // Diagnostics.
    let delta = edges.map { $0.delta }
    let delta0 = edges.map { $0.delta0 }
    let connected = (0..<K).filter { degree[$0] > 0 }
    let sConnected = connected.map { S[$0] }
    func varies(_ v: [Double]) -> Bool { v.count > 1 && sampleSD(v) > 0 }

    let degreeShare = varies(delta) && varies(delta0) ? pow(pearsonCorrelation(delta, delta0), 2) : .nan
    let s0Connected = connected.map { S0[$0] }
    let corSS0 = varies(sConnected) && varies(s0Connected) ? pearsonCorrelation(sConnected, s0Connected) : .nan
    let kConnected = connected.map { Double(degree[$0]) }
    let corSDegree = varies(sConnected) && varies(kConnected) ? pearsonCorrelation(sConnected, kConnected) : .nan
    let fit = edges.indices.map { S[fromIndex[$0]] - S[toIndex[$0]] }
    let sumDeltaSquared = delta.reduce(0) { $0 + $1 * $1 }
    let gradientShare = sumDeltaSquared > 0 ? fit.reduce(0) { $0 + $1 * $1 } / sumDeltaSquared : .nan

    var decomposition: DeltaBarDecomposition?
    if x != nil {
        let sumDelta = delta.reduce(0, +)
        let reproduced = (0..<K).reduce(0.0) { $0 + S[$1] * orientation[$1] }
        decomposition = DeltaBarDecomposition(sumDelta: sumDelta, reproduced: reproduced,
                                              residual: sumDelta - reproduced)
    }

    let scores = (0..<K).map { i in
        SourceSinkScore(stratum: names[i], s: S[i], gravity: gravity[i], balance: balance[i],
                        degree: degree[i], component: component[i], s0: S0[i],
                        n: x == nil ? nil : orientation[i])
    }
    return SourceSinkResult(scores: scores, degreeShare: degreeShare, corSS0: corSS0,
                            corSDegree: corSDegree, gradientShare: gradientShare,
                            gamma: weights == nil ? gamma : .nan, deltaBarDecomposition: decomposition)
}
