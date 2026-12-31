//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSnapshot+Geography.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Graph
import Matrix

extension GraphSnapshot {

    /// The graph with only the nodes that have coordinates, and those nodes' great-circle distances.
    ///
    /// - Returns: Distances in kilometres in node order, infinite where a node has no coordinates.
    func greatCircleDistances() -> Matrix {
        let points = nodes.map { node in
            node.latitude.flatMap { latitude in
                node.longitude.map { CLLocationCoordinate2D(latitude: latitude, longitude: $0) }
            }
        }
        let result = Matrix(nodes.count, nodes.count, Double.infinity)
        result.rowNames = nodes.map(\.name)
        result.colNames = nodes.map(\.name)
        for i in nodes.indices {
            result[i, i] = 0
            for j in nodes.indices where j != i {
                if let a = points[i], let b = points[j] { result[i, j] = GreatCircle.distance(a, b) }
            }
        }
        return result
    }
}
