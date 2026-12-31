//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSourceSinkCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Scores nodes as sources or sinks.
public enum GraphSourceSinkCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_source_sink", title: "Source–sink scores",
        summary: "Genetic gravity: scores each population as a source (positive) or sink (negative) of gene flow from "
            + "the asymmetry of its neighbourhood in a population graph.",
        synonyms: ["genetic gravity", "directional gene flow", "asymmetry", "source and sink"],
        example: "Which populations are sources of migrants?", accepts: .graph,
        requirements: [DataRequirement(3, .nodes), DataRequirement(2, .edges)],
        parameters: [
            ParameterDescription("gamma", "The kernel’s bandwidth multiplier.", .number(0.001...1000),
                                 whenOmitted: .uses(.number(0.5))),
            ParameterDescription("table", "Whether to list scores for the nodes or asymmetries for the edges.",
                                 .choice([
                ParameterChoice("nodes", "Nodes", synonyms: ["populations", "scores"]),
                ParameterChoice("edges", "Edges", synonyms: ["asymmetries"]),
            ]), whenOmitted: .uses(.text("nodes"))),
        ])

    /// Scores the nodes.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The bandwidth and table.
    ///   - context: The graph's name.
    /// - Returns: A table and the degree diagnostics to report with it.
    /// - Throws: A ``RequestProblem`` if the scores can't be computed.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let graph = input.makeGraph(), gamma = arguments.number("gamma") ?? 0.5
        guard let result = SourceSinkScores(graph: graph, gamma: gamma),
              let edges = GravityEdges(graph: graph, gamma: gamma) else {
            throw RequestProblem("The scores can’t be computed for this graph.")
        }
        let table: ResultTable
        if arguments.text("table") == "edges" {
            table = ResultTable([
                FigureColumn(name: "from", values: .text(edges.map { $0.delta >= 0 ? $0.from : $0.to })),
                FigureColumn(name: "to", values: .text(edges.map { $0.delta >= 0 ? $0.to : $0.from })),
                FigureColumn(name: "weight", values: .numbers(edges.map(\.weight))),
                FigureColumn(name: "asymmetry", values: .numbers(edges.map { abs($0.delta) })),
            ], caption: "Each edge runs from the source to the sink end; asymmetry is the difference between the "
                + "weights its ends hold in each other’s neighbourhoods.")
        } else {
            let scores = result.scores.sorted { $0.s > $1.s }
            table = ResultTable([
                FigureColumn(name: "node", values: .text(scores.map(\.stratum))),
                FigureColumn(name: "S", values: .numbers(scores.map(\.s))),
                FigureColumn(name: "gravity", values: .numbers(scores.map(\.gravity))),
                FigureColumn(name: "degree", values: .numbers(scores.map { Double($0.degree) })),
                FigureColumn(name: "component", values: .numbers(scores.map { Double($0.component) })),
            ], caption: "S is centred within each connected component: higher is more of a source.")
        }
        let text = "Degree alone explains \(ResultTable.text(result.degreeShare)) of the asymmetry (R²), and the "
            + "scores correlate with degree at \(ResultTable.text(result.corSDegree)). Report both with the scores."
        return CapabilityOutput(ResultDocument("Source–sink scores", [.table(table), .text(text)]))
    }
}
