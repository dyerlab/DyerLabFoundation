//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeSupportCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Bootstraps a population graph's edges.
public enum EdgeSupportCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "edge_support", title: "Edge support",
        summary: "How often each edge of the population graph reappears when individuals are resampled within "
            + "populations.",
        synonyms: ["bootstrap", "edge stability", "edge probability"], example: "How well supported are the edges?",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(3, .graphPopulations)],
        parameters: [
            ParameterDescription("bootstraps", "How many times to resample. Each rebuilds the graph.",
                                 .integer(1...10_000), whenOmitted: .uses(.integer(199))),
            .level, .seed,
        ])

    /// Resamples the individuals.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The bootstraps, level and seed.
    ///   - context: The dataset's name.
    /// - Returns: A table with a row per edge.
    /// - Throws: A `RequestProblem` if there are too few large populations.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let sample = input.adultsByStratum(atLeast: minimumBootstrapStratum, level: arguments.text("level"))
        let data = input.matrix.subset(individuals: sample.rows).multivariateMatrix()
        guard Set(sample.names).count >= 3,
              let edges = PermutePopgraph(data: data, groups: sample.names, bootstraps: arguments.integer("bootstraps"),
                                          seed: arguments.integer("seed")) else {
            throw RequestProblem("Resampling needs at least three populations of \(minimumBootstrapStratum) or more, "
                                 + "and loci that vary.")
        }
        let sorted = edges.sorted { $0.probability > $1.probability }
        let table = ResultTable([
            FigureColumn(name: "from", values: .text(sorted.map(\.from))),
            FigureColumn(name: "to", values: .text(sorted.map(\.to))),
            FigureColumn(name: "weight", values: .numbers(sorted.map(\.weight))),
            FigureColumn(name: "support", values: .numbers(sorted.map(\.probability))),
        ], caption: "Support is the share of resampled graphs that have the edge.")
        return CapabilityOutput(ResultDocument(
            "Edge support", [.table(table)], notes: sample.omitted.isEmpty ? []
                : [.method("Left out for fewer than \(minimumBootstrapStratum) individuals: "
                           + sample.omitted.joined(separator: ", ") + ".")]))
    }
}
