//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeStability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Graph
import Foundation

/// One edge's bootstrap stability — gstudio's `decorate_graph(orig, A)`
/// output flattened to a row per edge of the observed graph.
public struct EdgeStability: Sendable, Equatable {
    /// Edge's first endpoint.
    public let from: String
    /// Edge's second endpoint.
    public let to: String
    /// The observed edge weight (`PopulationGraph(x:groups:)`'s conditional
    /// distance) — unaffected by resampling.
    public let weight: Double
    /// Proportion of bootstrap resamples (`0...1`) in which this edge
    /// appeared in the re-estimated graph — its topological support.
    public let probability: Double
}
