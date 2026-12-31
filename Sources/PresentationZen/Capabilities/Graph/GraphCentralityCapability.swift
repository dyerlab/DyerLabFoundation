//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphCentralityCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Measures how central each node is.
public enum GraphCentralityCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_centrality", title: "Centrality",
        summary: "How central each node is: degree, closeness and betweenness.",
        isNotFor: "Whether nodes are sources or sinks of migrants: use graph_source_sink.",
        synonyms: ["hubs", "most connected nodes", "importance"], example: "Which populations are the hubs?",
        accepts: .graph, requirements: [DataRequirement(3, .nodes), DataRequirement(1, .edges)],
        parameters: [
            ParameterDescription("measures", "The measures of centrality.", .choice([
                ParameterChoice("degree", "Degree", synonyms: ["number of connections"]),
                ParameterChoice("closeness", "Closeness"), ParameterChoice("betweenness", "Betweenness"),
            ]), allowsSeveral: true, whenOmitted: .uses(.list(["degree", "closeness", "betweenness"]))),
            .output(),
        ])

    /// Measures the nodes.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The measures and form.
    ///   - context: The graph's name.
    /// - Returns: A table, or a plot per measure.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let graph = input.makeSymmetricGraph()
        let names = graph.nodes.map(\.name)
        let measures = arguments.list("measures") ?? []
        let columns = measures.map { measure in
            let values = switch measure {
            case "degree": names.map { Double(graph.undirectedDegree(of: $0)) }
            case "closeness": ClosenessCentrality(graph: graph)
            default: input.normalizedBetweenness()
            }
            return FigureColumn(name: measure, role: .y, values: .numbers(values))
        }
        let caption = "Paths are weighted by the edges. Closeness is the inverse of a node’s mean distance to the "
            + "nodes it can reach; betweenness is the share of shortest paths between other nodes that pass through "
            + "it, ties counting for a share each."
        if arguments.text("output") == "plot" {
            return CapabilityOutput(ResultDocument("Centrality", columns.map { column in
                .plot(ResultPlot(ResultTable([FigureColumn(name: "node", role: .x, values: .text(names)), column],
                                             caption: caption), form: .bars, xLabel: "Node", yLabel: column.name))
            }))
        }
        let table = ResultTable([FigureColumn(name: "node", values: .text(names))] + columns, caption: caption)
        return CapabilityOutput(ResultDocument("Centrality", [.table(table)]))
    }
}
