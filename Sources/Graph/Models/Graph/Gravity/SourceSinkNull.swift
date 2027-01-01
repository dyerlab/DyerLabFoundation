//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkNull.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The null distribution
/// ``SourceSinkTest(graph:x:gamma:permutations:null:interior:edgeMargin:returnNull:weights:seed:)`` compares `r(S, x)`
/// against.
public enum SourceSinkNull {
    /// Moran spectral randomization of `S` on the graph's kernel-weighted
    /// adjacency `exp(−e² / 2b̄²)` (`b̄` the mean edge weight) — gstudio's
    /// default `null = "graph"`.
    case graph
    /// Plain permutation of `S` (`null = "permute"`).
    case permute
    /// Moran spectral randomization on a user-supplied `n × n` adjacency, in
    /// node order or with node row/column names (`null = "adjacency"`).
    case adjacency(Matrix)
}
