//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphRandomization.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The randomisation strategy for ``RandomizeGraph(graph:mode:seed:)``.
public enum GraphRandomization: Sendable {
    /// Shuffle which node pairs are connected, keeping the edge count. The
    /// result is unweighted and its degree sequence is not preserved.
    case full
    /// Rewire by repeated degree-preserving edge swaps (`10 × edges` attempts),
    /// rejecting any swap that would create a self-loop or a multi-edge. Every
    /// node keeps its degree, the result is always a simple graph, and the
    /// original vertex order is kept.
    case degree
}
