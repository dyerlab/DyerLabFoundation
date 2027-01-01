//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TotalDegreeCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes total degree centrality for all nodes.
///
/// Total degree is the sum of in-degree and out-degree for each node.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector where element i is the total degree of node i
public func TotalDegreeCentrality(graph: Graph) -> Vector {
    OutDegreeCentrality(graph: graph) + InDegreeCentrality(graph: graph)
}
