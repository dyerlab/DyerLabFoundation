//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphBandwidth.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// How ``GraphAsymmetries(graph:bandwidth:scale:)`` sets the per-node kernel
/// bandwidth `bᵢ`.
enum GraphBandwidth: Sendable {
    /// The canonical local estimator `bᵢ = sᵢ / kᵢ` (mean incident edge weight).
    case local
    /// A single fixed bandwidth applied to every node.
    case fixed(Double)
    /// A custom bandwidth per node, keyed by node name. Every node in the graph
    /// must have an entry.
    case perNode([String: Double])
}
