//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  weightMatrix.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Fills a neighbourhood-weight matrix from per-edge weights.
///
/// - Parameters:
///   - graph: The graph.
///   - edges: Each edge's ends with `w_{to|from}` and `w_{from|to}`.
/// - Returns: The matrix, zero for non-adjacent pairs and `NaN` on the diagonal.
func weightMatrix(_ graph: Graph, _ edges: [(from: String, to: String, away: Double, back: Double)]) -> Matrix {
    let names = graph.nodes.map { $0.name }
    let indexOf = Dictionary(names.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
    let W = Matrix(names.count, names.count, 0.0)
    W.rowNames = names
    W.colNames = names
    for edge in edges {
        guard let f = indexOf[edge.from], let t = indexOf[edge.to] else { continue }
        W[f, t] = edge.away
        W[t, f] = edge.back
    }
    for i in names.indices { W[i, i] = .nan }
    return W
}
