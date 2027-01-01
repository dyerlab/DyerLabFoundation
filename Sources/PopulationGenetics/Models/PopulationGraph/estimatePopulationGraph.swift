//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  estimatePopulationGraph.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Graph

/// Builds a population graph and reports the design behind it, as gstudio's `popgraph()` records in the graph's
/// `"design"` attribute.
///
/// - Parameters:
///   - x: An N×P numeric matrix (N individuals, P variables).
///   - groups: The stratum of each row.
///   - alpha: Significance level for edge retention (default `0.05`).
///   - tol: Tolerance for retaining rotated/discriminant variables (default `1.0e-4`).
/// - Returns: The graph of ``PopulationGraph(x:groups:alpha:tol:)`` and its design, or `nil` where that is `nil`.
public func estimatePopulationGraph(x: Matrix, groups: [String], alpha: Double = 0.05, tol: Double = 1.0e-4)
    -> (graph: Graph, design: PopulationGraphDesign)? {
    guard let core = popgraphCore(x: x, groups: groups, alpha: alpha, tol: tol) else { return nil }
    return (Graph(adjacency: core.D, weighted: true, nodeSize: core.nodeSize), core.design)
}
