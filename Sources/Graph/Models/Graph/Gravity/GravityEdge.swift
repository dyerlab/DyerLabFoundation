//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GravityEdge.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// One edge of ``GravityEdges(graph:gamma:x:weights:)`` — mirrors a row of gstudio's
/// `gravity_edges()` table.
public struct GravityEdge: Sendable, Equatable {
    /// The edge's first endpoint (the upstream end when a covariate `x` is given).
    public let from: String
    /// The edge's second endpoint.
    public let to: String
    /// The edge weight (conditional genetic distance).
    public let weight: Double
    /// `w_{from|to}`: the weight `from` holds in `to`'s neighbourhood.
    public let wFrom: Double
    /// `w_{to|from}`: the weight `to` holds in `from`'s neighbourhood.
    public let wTo: Double
    /// The gravity asymmetry `Δ_{from→to} = w_{from|to} − w_{to|from}`;
    /// positive when `from` is the source.
    public let delta: Double
    /// The degree-only term `Δ⁰ = 1/k_to − 1/k_from`.
    public let delta0: Double
}
