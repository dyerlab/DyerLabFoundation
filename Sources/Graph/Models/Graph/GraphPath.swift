//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphPath.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The shortest path between two nodes of a graph.
public struct GraphPath: Sendable, Hashable, Identifiable {

    /// The nodes on the path, both ends included.
    public let nodes: [String]

    /// The path's conditional genetic distance: the sum of its edge weights.
    public let geneticDistance: Double

    /// The physical distance between its ends, in a straight line; `nil` if unknown.
    public let distance: Double?

    /// The log ratio of the genetic distance to that expected at this physical distance, centred over the pairs:
    /// positive when the ends are genetically farther apart than their separation implies. `nil` without a usable
    /// distance.
    public let contortion: Double?

    /// One end.
    public var from: String { nodes.first ?? "" }

    /// The other end.
    public var to: String { nodes.last ?? "" }

    /// The number of edges on the path; 1 where the ends are neighbours.
    public var steps: Int { nodes.count - 1 }

    /// The nodes on the path.
    public var id: [String] { nodes }
}
