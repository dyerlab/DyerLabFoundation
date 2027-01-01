//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ContortionReference.swift
//  Graph
//
//  What an edge's genetic distance is compared with when measuring contortion.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What an edge's genetic distance is compared with when measuring its contortion.
public enum ContortionReference: String, Sendable, CaseIterable, Codable {

    /// The genetic distance expected at the edge's physical length, from the graph's isolation by graph distance: the
    /// least-squares line of cGD on physical distance over every connected pair of nodes.
    ///
    /// This is the projection view, and the one for locating barriers and corridors. gstudio's `mode = "spatial"`.
    case isolationByGraphDistance = "spatial"

    /// The graph's typical edge: genetic distance per unit of physical distance, relative to the graph as a whole.
    ///
    /// An edge's cGD often doesn't grow with its length, so this largely separates short edges from long ones. Use it
    /// for questions in graph space, such as whether genetic covariance differs between them. gstudio's
    /// `mode = "graph"`.
    case typicalEdge = "graph"
}
