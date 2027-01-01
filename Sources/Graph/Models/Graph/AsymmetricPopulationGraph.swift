//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AsymmetricPopulationGraph.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Converts an undirected population graph into a directed one whose edge
/// weights are the directional partial distances from
/// ``AsymmetricWeights(graph:perplexity:tolerance:maxIterations:)`` — a port of
/// gstudio's `asymmetric_popgraph()`.
///
/// Each undirected edge `(i, j)` becomes two directed edges: `i → j` with
/// weight `dij` and `j → i` with weight `dji`. Node names, sizes, colours,
/// coordinates, and attributes are carried over. The total edge weight of the
/// result equals the total conditional genetic distance of the input.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - perplexity: Target perplexity for the per-node bandwidth search (default `4`).
///   - tolerance: Convergence tolerance on the perplexity match (default `1e-5`).
///   - maxIterations: Maximum bandwidth binary-search iterations (default `100`).
/// - Returns: A directed graph with twice as many edges as the input.
public func AsymmetricPopulationGraph(graph: Graph,
                                      perplexity: Double = 4,
                                      tolerance: Double = 1e-5,
                                      maxIterations: Int = 100) -> Graph {

    let weights = AsymmetricWeights(graph: graph,
                                    perplexity: perplexity,
                                    tolerance: tolerance,
                                    maxIterations: maxIterations)

    let newNodes = graph.nodes.map { source -> Node in
        let copy = Node(name: source.name, size: source.size, color: source.color,
                        categoricalAttributes: source.categoricalAttributes,
                        continuousAttributes: source.continuousAttributes)
        if let coordinate = source.coordinate { copy.coordinate = coordinate }
        return copy
    }
    let nodeByName = Dictionary(uniqueKeysWithValues: newNodes.map { ($0.name, $0) })

    var edges: [Edge] = []
    for weight in weights {
        guard let from = nodeByName[weight.from], let to = nodeByName[weight.to] else { continue }
        edges.append(Edge(fromNode: from, toNode: to, weight: weight.dij))
        edges.append(Edge(fromNode: to, toNode: from, weight: weight.dji))
    }

    return Graph(nodes: newNodes, edges: edges)
}
