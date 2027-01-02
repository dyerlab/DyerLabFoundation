//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkGradientCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix
import PresentationZen

/// Tests source–sink scores along a geographic axis.
public enum SourceSinkGradientCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "source_sink_gradient", title: "Source–sink gradient",
        summary: "Whether populations’ source–sink scores change along latitude or longitude, tested against a null "
            + "that keeps the scores’ structure on the graph.",
        isNotFor: "Listing the scores: use graph_source_sink.",
        synonyms: ["direction of gene flow", "range expansion", "gravity gradient"],
        example: "Does gene flow run from south to north?", accepts: .graph,
        requirements: [DataRequirement(4, .locatedNodes), DataRequirement(3, .edges)],
        parameters: [
            ParameterDescription("axis", "The axis. Positive r means sources lie to the north or east.", .choice([
                ParameterChoice("latitude", "Latitude", synonyms: ["north-south"]),
                ParameterChoice("longitude", "Longitude", synonyms: ["east-west"]),
            ])),
            ParameterDescription("gamma", "The kernel’s bandwidth multiplier.", .number(0.001...1000),
                                 whenOmitted: .uses(.number(0.5))),
            .permutations(default: 999), .seed,
        ])

    /// Runs the test.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The axis, bandwidth, permutations and seed.
    ///   - context: The graph's name.
    /// - Returns: The test and a scatter plot.
    /// - Throws: A `RequestProblem` if a node has no coordinates or the test can't be computed.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let axis = arguments.text("axis") ?? "latitude", count = arguments.integer("permutations")
        let positions = Dictionary(input.nodes.compactMap { node in
            (axis == "latitude" ? node.latitude : node.longitude).map { (node.name, $0) }
        }, uniquingKeysWith: { first, _ in first })
        guard positions.count == input.nodes.count else {
            throw RequestProblem("Every node needs coordinates; "
                                 + "\((input.nodes.count - positions.count).reportText) have none.")
        }
        guard let test = SourceSinkTest(graph: input.makeGraph(), x: positions, gamma: arguments.number("gamma") ?? 0.5,
                                        permutations: count, seed: arguments.integer("seed")) else {
            throw RequestProblem("The gradient can’t be tested on this graph.")
        }
        let rows: [(name: String, value: Double?)] = [
            ("r (Spearman)", test.statistic), ("P", count > 0 ? test.pValue : nil),
            ("nodes", Double(test.nodes)), ("degree share", test.degreeShare),
        ]
        let scores = test.scores.scores
        let significance = count > 0
            ? "P is two-sided, from \(count.reportText) Moran spectral randomizations on the graph, which keep the "
                + "spatial pattern of the scores (random seed \(arguments.integer("seed")))."
            : "Significance was not tested."
        let methods = "Each node’s source–sink score was correlated with its \(axis) by Spearman’s rank correlation. "
            + significance
        let correlation = AnalysisReport.number(test.statistic), share = AnalysisReport.number(test.degreeShare)
        let p = count > 0 ? " (\(AnalysisReport.pValue(test.pValue)))" : ""
        let results = "The scores and \(axis) have a rank correlation of \(correlation)\(p). Degree alone explains "
            + "\(share) of the asymmetry."
        return CapabilityOutput(ResultDocument("Source–sink gradient", [
            .plot(ResultPlot(ResultTable([
                FigureColumn(name: axis, role: .x, values: .numbers(scores.map { positions[$0.stratum] })),
                FigureColumn(name: "S", role: .y, values: .numbers(scores.map(\.s))),
            ]), form: .scatter, xLabel: axis.capitalized, yLabel: "Source–sink score S")),
            .table(ResultTable(statistics: rows, caption: "The degree share is the asymmetry that degree alone "
                                   + "explains.")),
        ], methods: methods, results: results))
    }
}
