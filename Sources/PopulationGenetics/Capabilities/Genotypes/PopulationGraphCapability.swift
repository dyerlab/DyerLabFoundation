//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import PresentationZen

/// Estimates a population graph.
public enum PopulationGraphCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "population_graph", title: "Population graph",
        summary: "Estimates a population graph (popgraph): the network of conditional genetic covariance among "
            + "populations, as a new graph dataset.",
        synonyms: ["popgraph", "genetic network", "population network"], example: "Estimate a population graph",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(3, .graphPopulations)],
        parameters: [.level], makes: .graph)

    /// Estimates the graph.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The level.
    ///   - context: The dataset's name.
    /// - Returns: A summary, and the graph as a dataset.
    /// - Throws: A `RequestProblem` if it can't be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let level = arguments.text("level")
        guard let estimate = PopulationGraphBuilder.estimate(from: input, level: level) else {
            throw RequestProblem("A population graph can’t be estimated from these genotypes.")
        }
        let graph = PopulationGraphBuilder.decorated(estimate, from: input, level: level)
        let excluded = PopulationGraphBuilder.Eligibility(dataset: input, level: level).excluded.map(\.name)
        let result = GraphSummaryCapability.perform(graph, arguments, context: context).result
        var notes: [ResultNote] = excluded.isEmpty ? []
            : [.method("Left out for fewer than \(PopulationGraphBuilder.minimumPopulationSize) individuals: "
                       + excluded.joined(separator: ", ") + ".")]
        let unplaced = graph.nodes.filter { $0.latitude == nil || $0.longitude == nil }.map(\.name)
        if !unplaced.isEmpty {
            let names = unplaced.count == graph.nodes.count ? "all" : unplaced.joined(separator: ", ")
            notes.append(.result("Nodes without coordinates, which can’t be used in tests of isolation by distance or "
                                 + "drawn on a map: \(names)."))
        }
        return CapabilityOutput(
            ResultDocument("Population graph", result.blocks + [.table(graph.nodeTable(
                first: ["N"] + PopulationGraphBuilder.nodeStatistics.map(\.rawValue),
                caption: "What the nodes carry from the genotypes: mean coordinates, sample size N, diversity averaged "
                    + "over loci, and anything the populations were decorated with."))], notes: notes),
            dataset: DerivedDataset(name: "\(context.datasetName) popgraph", content: graph))
    }
}
