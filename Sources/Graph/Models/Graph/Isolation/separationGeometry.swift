//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  separationGeometry.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Separation `X[i][j]` and (when available) the forward indicator, in node order.
///
/// - Parameters:
///   - graph: The graph.
///   - separation: Each node's position on an axis, or the distances among them.
///   - needsForward: Whether the direction is required.
/// - Returns: How far apart each pair is, and whether the second of it is further forward than the first; `nil` if a
///   node has no position, the matrices don't fit, or a direction is needed and there is none.
func separationGeometry(_ graph: Graph, _ separation: GraphSeparation,
                                needsForward: Bool) -> (X: [[Double]], forward: [[Bool]]?)? {
    let names = graph.nodes.map { $0.name }
    let n = names.count
    switch separation {
    case .positions(let x):
        guard names.allSatisfy({ x[$0] != nil }) else { return nil }
        let xv = names.map { x[$0]! }
        let X = (0..<n).map { i in (0..<n).map { j in abs(xv[i] - xv[j]) } }
        let forward = (0..<n).map { i in (0..<n).map { j in xv[j] > xv[i] } }
        return (X, forward)
    case .distances(let distance, let forwardMatrix):
        guard let D = reorderMatrix(distance, to: names) else { return nil }
        let X = (0..<n).map { i in (0..<n).map { j in D[i, j] } }
        guard let forwardMatrix else { return needsForward ? nil : (X, nil) }
        guard let F = reorderMatrix(forwardMatrix, to: names) else { return nil }
        return (X, (0..<n).map { i in (0..<n).map { j in F[i, j] != 0 } })
    }
}
