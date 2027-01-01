//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SurfaceMask.swift
//  Graph
//
//  How far a gravity surface extends beyond the populations.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The part of the map a ``GravitySurface`` covers.
public enum SurfaceMask: String, Sendable, CaseIterable, Codable {

    /// Within a distance of the convex hull of a connected component.
    case hull

    /// Within a distance of a population.
    case nodes
}
