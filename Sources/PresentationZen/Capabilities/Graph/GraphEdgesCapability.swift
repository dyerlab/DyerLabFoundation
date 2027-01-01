//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphEdgesCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Lists a graph's edges.
public enum GraphEdgesCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_edges", title: "Edges", summary: "Lists the graph’s edges and their weights, smallest first.",
        synonyms: ["connections", "links"], example: "List the edges", accepts: .graph,
        requirements: [DataRequirement(1, .edges)],
        parameters: [ParameterDescription("nodes", "Only edges that touch these nodes.", .names(.nodes),
                                          allowsSeveral: true, whenOmitted: .means("all nodes"))])

    /// Lists the edges.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The nodes.
    ///   - context: The graph's name.
    /// - Returns: A table.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let wanted = arguments.list("nodes").map(Set.init)
        let edges = input.makeGraph().undirectedEdgeList().filter { edge in
            wanted.map { $0.contains(edge.from) || $0.contains(edge.to) } ?? true
        }.sorted { $0.weight < $1.weight }
        let table = ResultTable([
            FigureColumn(name: "from", values: .text(edges.map(\.from))),
            FigureColumn(name: "to", values: .text(edges.map(\.to))),
            FigureColumn(name: "weight", values: .numbers(edges.map(\.weight))),
        ], caption: "In a population graph, the weight is conditional genetic distance.")
        return CapabilityOutput(ResultDocument("Edges", [.table(table)]))
    }
}
