//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  randomizeFull.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Scatters a graph's edges at random among all the pairs of its nodes, each with a weight of 1.
///
/// - Parameters:
///   - graph: The graph, whose edges are taken as undirected.
///   - rng: The generator, advanced in place.
/// - Returns: The new graph, with the same nodes and number of edges.
func randomizeFull(_ graph: Graph, using rng: inout RMersenneTwister) -> Graph {
    let names = graph.nodes.map { $0.name }
    let k = names.count
    let adjacency = graph.undirectedAdjacency()

    // Column-major lower triangle, matching R's `e[lower.tri(e)]`.
    var values: [Double] = []
    for col in 0..<k {
        for row in (col + 1)..<k {
            values.append(adjacency[names[row]]?[names[col]] != nil ? 1.0 : 0.0)
        }
    }

    let shuffled = rng.sample(values)

    // Refill the lower triangle in the same column-major order, symmetrise.
    var newAdjacency = [[Double]](repeating: [Double](repeating: 0.0, count: k), count: k)
    var index = 0
    for col in 0..<k {
        for row in (col + 1)..<k {
            newAdjacency[row][col] = shuffled[index]
            newAdjacency[col][row] = shuffled[index]
            index += 1
        }
    }

    // Preserve the original vertex set and order (R drops names here; keeping
    // them is strictly more useful and topologically identical).
    let newNodes = graph.nodes.map { source -> Node in
        let copy = Node(name: source.name, size: source.size, color: source.color,
                        categoricalAttributes: source.categoricalAttributes,
                        continuousAttributes: source.continuousAttributes)
        if let coordinate = source.coordinate { copy.coordinate = coordinate }
        return copy
    }
    var edges: [Edge] = []
    for i in 0..<k {
        for j in (i + 1)..<k where newAdjacency[i][j] != 0.0 {
            edges.append(Edge(fromNode: newNodes[i], toNode: newNodes[j], weight: 1.0))
        }
    }
    return Graph(nodes: newNodes, edges: edges)
}
