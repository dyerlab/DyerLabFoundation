//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphDiagnosticsCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Checks whether a sample supports a population graph.
public enum PopulationGraphDiagnosticsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "population_graph_diagnostics", title: "Population graph diagnostics",
        summary: "Checks whether the sampling (individuals, loci, diversity) can support a population graph, and what "
            + "about the estimated graph needs caution.",
        synonyms: ["sampling adequacy", "is my sample big enough"],
        example: "Is this sample good enough for a popgraph?",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(4, .graphPopulations)],
        parameters: [.level])

    /// Runs the checks.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The level.
    ///   - context: The dataset's name.
    /// - Returns: A table of checks.
    /// - Throws: A `RequestProblem` if the graph can't be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let sample = input.adultsByStratum(atLeast: PopulationGraphBuilder.minimumPopulationSize,
                                           level: arguments.text("level"))
        guard let result = PopulationGraphDiagnostics(matrix: input.matrix.subset(individuals: sample.rows),
                                                      strata: sample.names) else {
            throw RequestProblem("The diagnostics need at least four populations and a locus that varies.")
        }
        let checks = result.checks
        let table = ResultTable([
            FigureColumn(name: "section", values: .text(checks.map(\.section.rawValue))),
            FigureColumn(name: "check", values: .text(checks.map(\.name))),
            FigureColumn(name: "value", values: .text(checks.map(\.value))),
            FigureColumn(name: "threshold", values: .text(checks.map(\.threshold))),
            FigureColumn(name: "status", values: .text(checks.map { $0.status?.rawValue })),
            FigureColumn(name: "note", values: .text(checks.map(\.note))),
        ])
        return CapabilityOutput(ResultDocument(
            "Population graph diagnostics", [.table(table)], notes: sample.omitted.isEmpty ? []
                : [.method("Left out for too few individuals: \(sample.omitted.joined(separator: ", ")).")]))
    }
}
