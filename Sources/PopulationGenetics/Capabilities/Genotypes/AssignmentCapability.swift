//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Assigns individuals to populations.
public enum AssignmentCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "assignment", title: "Assignment test",
        summary: "Assigns each individual to the population its genotype is most likely from, leaving it out of its "
            + "own population’s frequencies, and reports how many return to where they were sampled.",
        isNotFor: "Clusters found without using the populations: use admixture.",
        synonyms: ["population assignment", "migrants", "origin"], example: "Which individuals look like migrants?",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(2, .populations)],
        parameters: [.level])

    /// Assigns the individuals.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The level.
    ///   - context: The dataset's name.
    /// - Returns: A table per population, and one of the individuals assigned elsewhere.
    /// - Throws: A `RequestProblem` if no one can be assigned.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let sample = input.adultsByStratum(level: arguments.text("level"))
        let options = AnalysisOptions(iterations: 0)
        guard let run = AssignmentAnalysis(matrix: input.matrix.subset(individuals: sample.rows), strata: sample.names)?
            .perform(options: options) else { throw RequestProblem("No individual can be assigned.") }
        let outcome = run.outcome
        let assigned = outcome.strata.map { name in
            outcome.individuals.filter { $0.stratum == name && $0.assigned != nil }
        }
        let populations = ResultTable([
            FigureColumn(name: "sampled in", values: .text(outcome.strata)),
            FigureColumn(name: "assigned", values: .numbers(assigned.map { Double($0.count) })),
            FigureColumn(name: "returned", values: .numbers(assigned.map { group in
                Double(group.count { $0.assigned == $0.stratum })
            })),
            FigureColumn(name: "share", values: .numbers(assigned.map { group in
                group.isEmpty ? nil : Double(group.count { $0.assigned == $0.stratum }) / Double(group.count)
            })),
        ], caption: "Individuals assigned to the population they were sampled in.")
        let moved = outcome.individuals.filter { $0.assigned != nil && $0.assigned != $0.stratum }
        // The analysis counts individuals from 1, as R does.
        let individuals = ResultTable([
            FigureColumn(name: "individual", values: .text(moved.map {
                input.matrix.individuals[sample.rows[$0.ordinal - AssignmentCapability.firstOrdinal(outcome)]].name
            })),
            FigureColumn(name: "sampled in", values: .text(moved.map(\.stratum))),
            FigureColumn(name: "assigned to", values: .text(moved.map(\.assigned))),
            FigureColumn(name: "posterior", values: .numbers(moved.map(\.posterior))),
        ], caption: "Individuals assigned to another population.")
        return CapabilityOutput(ResultDocument("Assignment test", [.table(populations), .table(individuals)],
                                               report: run.report))
    }

    /// The first individual of an outcome, which tells which population it is for.
    private static func firstOrdinal(_ outcome: AssignmentOutcome) -> Int { outcome.individuals.first?.ordinal ?? 0 }
}
