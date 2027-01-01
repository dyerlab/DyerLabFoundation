//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalConditionalGeneticDistanceGraph.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The directed graph of directional conditional genetic distance — a port of
/// gstudio's `dcgd(graph, output = "graph")`.
///
/// Each undirected edge `(u, v)` with conditional genetic distance `e` is split
/// into two arcs by the neighbourhood weights `w_{v|u}` and `w_{u|v}`:
/// `u → v` carries `e · w_{v|u} / (w_{v|u} + w_{u|v})` and `v → u` the
/// remainder (an even split if both weights are zero), so the two arcs sum to
/// `e`. Arcs are shorter in the direction of gene flow.
///
/// - Parameters:
///   - graph: An undirected, weighted graph.
///   - gamma: Bandwidth multiplier (default `0.5`); see
///     ``NeighbourhoodWeights(graph:gamma:)``.
/// - Returns: A directed graph with every original node (same order and
///   attributes) and two arcs per edge — all forward arcs, then all reverse
///   arcs — or `nil` if `gamma` is not positive.
public func DirectionalConditionalGeneticDistanceGraph(graph: Graph, gamma: Double = 0.5) -> Graph? {
    guard let arcs = directionalArcs(graph, gamma: gamma) else { return nil }
    let newNodes = graph.nodes.map { source -> Node in
        let copy = Node(name: source.name, size: source.size, color: source.color,
                        categoricalAttributes: source.categoricalAttributes,
                        continuousAttributes: source.continuousAttributes)
        if let coordinate = source.coordinate { copy.coordinate = coordinate }
        return copy
    }
    let edges = arcs.map { Edge(fromNode: newNodes[$0.from], toNode: newNodes[$0.to], weight: $0.weight) }
    return Graph(nodes: newNodes, edges: edges)
}
