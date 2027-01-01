//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KamadaKawaiWeighting.swift
//  Graph
//
//  Created by Rodney Dyer on 2026.10.21.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// How edge weights become the graph-theoretic distances Kamada–Kawai tries to
/// reproduce as Euclidean distances.
public enum KamadaKawaiWeighting: Sendable, Equatable {
    /// Every edge has length 1, so distances are hop counts.
    case unweighted

    /// Edge weights are used as edge lengths as-is.
    case edgeWeights

    /// Edge weights plus `medianFraction × median(weight)`, as in gstudio's
    /// `layout = "kk"`.
    /// The floor stops near-zero genetic distances from collapsing nodes onto
    /// each other. `0.25` matches gstudio.
    case flooredEdgeWeights(medianFraction: Double = 0.25)

    /// The lengths this gives a graph's edges.
    ///
    /// - Parameter neighbours: The graph's neighbour lists, with their weights.
    /// - Returns: The same lists with lengths in place of weights.
    /// - Throws: ``KamadaKawaiError/nonPositiveWeight(_:)`` if a length isn't a positive number.
    func lengths(_ neighbours: [[(node: Int, weight: Double)]]) throws -> [[(node: Int, weight: Double)]] {
        let length: (Double) -> Double
        switch self {
        case .unweighted: length = { _ in 1 }
        case .edgeWeights: length = { $0 }
        case .flooredEdgeWeights(let fraction):
            // Every edge is listed twice, which leaves the median as it is.
            let sorted = neighbours.joined().map(\.weight).sorted()
            let median = sorted.isEmpty ? 0 : (sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
            length = { $0 + fraction * median }
        }
        return try neighbours.map { list in
            try list.map { neighbour in
                let value = length(neighbour.weight)
                guard value > 0, value.isFinite else { throw KamadaKawaiError.nonPositiveWeight(neighbour.weight) }
                return (neighbour.node, value)
            }
        }
    }
}
