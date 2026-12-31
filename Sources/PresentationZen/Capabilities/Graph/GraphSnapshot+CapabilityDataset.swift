//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSnapshot+CapabilityDataset.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph

extension GraphSnapshot: CapabilityDataset {
    /// A graph.
    public static var kind: DatasetKind { .graph }

    /// How many nodes and edges it has, the nodes' names, and the numbers they carry.
    public var profile: DatasetProfile {
        let numbers = Set(nodes.flatMap(\.continuousAttributes.keys)).sorted()
        return DatasetProfile(kind: .graph, counts: [
            .nodes: nodes.count,
            // An undirected edge may be stored once or in each direction.
            .edges: Set(edges.lazy.filter { $0.fromNode != $0.toNode }.map { Set([$0.fromNode, $0.toNode]) }).count,
            .locatedNodes: nodes.count { $0.latitude != nil && $0.longitude != nil },
        ], names: [.nodes: nodes.map(\.name)].merging(numbers.isEmpty ? [:] : [.nodeNumbers: numbers]) { $1 })
    }

    /// The graph with every edge stored in both directions, for the functions that follow an edge's direction.
    ///
    /// - Returns: The graph, whose edges must be undirected and stored once.
    package func makeSymmetricGraph() -> Graph {
        let pairs = Set(edges.map { [$0.fromNode, $0.toNode] })
        let back = edges.filter { !pairs.contains([$0.toNode, $0.fromNode]) }.map {
            EdgeRecord(fromNode: $0.toNode, toNode: $0.fromNode, weight: $0.weight)
        }
        return GraphSnapshot(nodes: nodes, edges: edges + back).makeGraph()
    }
}
