//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphAsymmetryResult.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``GraphAsymmetries(graph:bandwidth:scale:)``.
struct GraphAsymmetryResult: Sendable {
    /// The kernel bandwidth used for each node, keyed by node name.
    let bandwidth: [String: Double]
    /// One entry per undirected edge, in ``Graph/undirectedEdgeList()`` order.
    let edges: [DirectionalEdge]
}
