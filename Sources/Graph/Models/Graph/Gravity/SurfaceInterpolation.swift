//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SurfaceInterpolation.swift
//  Graph
//
//  How a gravity surface fills in between populations.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// How a ``GravitySurface`` gets the value of a cell from the populations around it.
public enum SurfaceInterpolation: String, Sendable, CaseIterable, Codable {

    /// The mean of the populations' values, weighted by a Gaussian kernel on distance.
    case interpolate

    /// The value of the nearest population.
    case voronoi
}
