//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AsymmetricWeight.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// One undirected edge's directional decomposition, from
/// ``AsymmetricWeights(graph:perplexity:tolerance:maxIterations:)``.
public struct AsymmetricWeight: Sendable, Equatable {
    /// First endpoint `i` (``Graph/undirectedEdgeList()`` order).
    public let from: String
    /// Second endpoint `j`.
    public let to: String
    /// `p_{j|i}`: conditional probability of `j` given `i`, normalised across
    /// `i`'s neighbours.
    public let pij: Double
    /// `p_{i|j}`: conditional probability of `i` given `j`.
    public let pji: Double
    /// The conditional genetic distance (edge weight) from the input graph.
    public let cGD: Double
    /// Share of `cGD` allocated in the `i → j` direction: `cGD · pij / (pij + pji)`.
    public let dij: Double
    /// Share of `cGD` allocated in the `j → i` direction.
    public let dji: Double
    /// Directional bias `dij − dji` (positive favours `i → j`).
    public let delta: Double
}
