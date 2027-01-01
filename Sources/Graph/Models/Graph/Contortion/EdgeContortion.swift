//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortion.swift
//  Graph
//
//  Compression and extension of a population graph's edges in physical space, a port of the estimates of
//  gstudio's edge_contortion() (1.17). The bootstrap, which needs genotypes, is EdgeContortionAnalysis in
//  PopulationGenetics. Fixture: Tests/PopulationGeneticsTests/Fixtures/generate_contortion_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// How much one edge is distorted when the graph is placed in physical space.
public struct EdgeContortion: Sendable, Hashable {

    /// One end of the edge.
    public let from: String

    /// The other end.
    public let to: String

    /// The edge's weight: its conditional genetic distance.
    public let weight: Double

    /// The physical (or other non-genetic) distance between its ends; `nil` if unknown or not positive.
    public let distance: Double?

    /// The log ratio of the edge's genetic distance to its reference, 0 for the graph's typical edge.
    ///
    /// Positive edges are compressed: genetically longer than their physical length implies, suggesting a barrier.
    /// Negative edges are extended: genetically shorter, suggesting long-distance dispersal, a corridor or a recent
    /// connection. `nil` without a usable physical distance or positive expectation.
    public let contortion: Double?
}

extension Graph {

    /// A matrix among the nodes, reordered to match them.
    ///
    /// - Parameter matrix: A square matrix, named by node or in node order.
    /// - Returns: Its values in node order, or `nil` if it is the wrong size.
    package func nodeOrdered(_ matrix: Matrix) -> [[Double]]? {
        matrix.values(inOrderOf: nodes.map(\.name))
    }
}
