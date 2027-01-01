//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalEdge.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The directional weights for one undirected edge `(from, to)`.
struct DirectionalEdge: Sendable, Equatable {
    /// The first endpoint, as ordered by ``Graph/undirectedEdgeList()``.
    let from: String
    /// The second endpoint.
    let to: String
    /// `w_{from→to}`: the conditional probability that genetic signal
    /// originating at `from` reaches `to` rather than any other neighbour of
    /// `from`.
    let wAway: Double
    /// `w_{to→from}`: the same quantity in the reverse direction.
    let wTo: Double
    /// The asymmetry index `Δ = wAway − wTo`, in `(−1, 1)`. Positive means net
    /// introgression pressure from `from` toward `to`.
    let delta: Double
}
