//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphIsolationCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix
import PresentationZen

/// Tests distance through a graph against geographic distance.
public enum GraphIsolationCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "isolation_by_graph_distance", title: "Isolation by graph distance",
        summary: "A Mantel test of shortest-path distance through the graph (cGD) against great-circle distance "
            + "between its nodes.",
        isNotFor: "A test from genotypes: use isolation_by_distance on the genotype dataset.",
        synonyms: ["IBGD", "cGD against distance"], example: "Does cGD increase with geographic distance?",
        accepts: .graph, requirements: [DataRequirement(3, .locatedNodes), DataRequirement(2, .edges)],
        parameters: [.permutations(default: 999), .seed])

    /// Runs the test.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The permutations and seed.
    ///   - context: Told the progress.
    /// - Returns: The test and a scatter plot.
    /// - Throws: A `RequestProblem` if too few located nodes are connected.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let options = AnalysisOptions(iterations: arguments.integer("permutations"), seed: arguments.seed)
        guard let run = IsolationByGraphDistanceAnalysis(
            graph: input.makeGraph(), separation: .distances(input.greatCircleDistances(), forward: nil),
            separationLabel: "Great-circle distance (km)"
        )?.perform(options: options) else {
            throw RequestProblem("Too few located nodes are connected to test.")
        }
        let mantel = run.outcome.mantel
        let rows: [(name: String, value: Double?)] = [
            ("r", mantel.r), ("P", options.iterations > 0 ? mantel.pValue : nil),
            ("pairs", Double(mantel.pairCount)), ("slope", mantel.line?.slope),
        ]
        return CapabilityOutput(ResultDocument("Isolation by graph distance", [
            .table(ResultTable(statistics: rows, caption: options.iterations > 0
                               ? "P is one-sided, for a positive correlation." : "Not tested.")),
            .pairwise(run.outcome.scatter, caption: ""),
        ], report: run.report))
    }
}
