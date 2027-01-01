//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  unorderedEdgeKey.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Graph
import Foundation

/// An order-independent key for an unordered node pair, for matching an edge
/// across two edge lists regardless of endpoint orientation.
///
/// - Parameters:
///   - a: One endpoint's name.
///   - b: The other endpoint's name.
/// - Returns: The same key for `(a, b)` and `(b, a)`.
func unorderedEdgeKey(_ a: String, _ b: String) -> String {
    a <= b ? "\(a)\r\(b)" : "\(b)\r\(a)"
}
