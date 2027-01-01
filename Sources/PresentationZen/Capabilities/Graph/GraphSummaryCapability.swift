//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSummaryCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Describes a graph's size and connectedness.
public enum GraphSummaryCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_summary", title: "Graph summary",
        summary: "A graph’s nodes, edges, connected components, density, mean degree and diameter.",
        synonyms: ["topology", "network statistics", "connectedness"], example: "Summarize the graph",
        accepts: .graph, requirements: [DataRequirement(1, .nodes)])

    /// Describes the graph.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: None.
    ///   - context: The graph's name.
    /// - Returns: A table of properties.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let graph = input.makeGraph()
        let n = Double(graph.nodes.count), e = Double(graph.undirectedEdgeList().count)
        let distances = graph.weightedDistanceMatrix()
        // A component is numbered by its first node.
        let sizes = Dictionary(grouping: graph.nodes.indices) { i in
            graph.nodes.indices.first { distances[i, $0].isFinite } ?? i
        }.values.map(\.count).sorted(by: >)
        let lengths = graph.nodes.indices.flatMap { i in graph.nodes.indices.map { distances[i, $0] } }
        let rows: [(name: String, value: Double?)] = [
            ("nodes", n), ("edges", e), ("connected components", Double(sizes.count)),
            ("largest component", sizes.first.map(Double.init)), ("isolated nodes", Double(sizes.count { $0 == 1 })),
            ("density", n > 1 ? 2 * e / (n * (n - 1)) : nil), ("mean degree", 2 * e / n),
            ("diameter", lengths.filter(\.isFinite).max()),
        ]
        let table = ResultTable(statistics: rows, caption: "Density is the share of possible edges present. The "
                                + "diameter is the longest shortest path between connected nodes, in edge weight.")
        return CapabilityOutput(ResultDocument("Graph summary", [.table(table)]))
    }
}
