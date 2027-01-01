//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Graph+GreatCircle.swift
//  PopulationGenetics
//
//  Great-circle distances among a graph's nodes, the default physical distance for contortion and paths.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Graph
import Matrix

extension Graph {

    /// Great-circle distances between the nodes' coordinates, as gstudio's `strata_distance()` gives them.
    ///
    /// - Returns: Kilometres, in node order and named by node; `.nan` where either node has no coordinate.
    public func greatCircleDistances() -> Matrix {
        let result = Matrix(nodes.count, nodes.count, Double.nan)
        result.rowNames = nodes.map(\.name)
        result.colNames = result.rowNames
        for (i, first) in nodes.enumerated() {
            for (j, second) in nodes.enumerated() {
                guard let a = first.coordinate, let b = second.coordinate else { continue }
                result[i, j] = i == j ? 0 : GreatCircle.distance(a, b)
            }
        }
        return result
    }
}
