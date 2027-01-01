//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RarefactionCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Compares diversity at a common sample size.
public enum RarefactionCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "rarefaction", title: "Rarefaction",
        summary: "Diversity in each population at a common sample size, by drawing individuals repeatedly, with 95% "
            + "intervals.",
        isNotFor: "Diversity as sampled: use genetic_diversity.",
        synonyms: ["rarefied allelic richness", "equal sample size", "corrected for sample size"],
        example: "Compare allelic richness at equal sample sizes", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(1, .populations)],
        parameters: [
            ParameterDescription("statistic", "What to estimate.", .choice(DiversityType.capabilityChoices),
                                 whenOmitted: .uses(.text("Ae"))),
            ParameterDescription("size", "Individuals in each draw.", .integer(1...100_000),
                                 whenOmitted: .means("the smallest genotyped population at each locus")),
            ParameterDescription("draws", "How many draws.", .integer(1...99_999), whenOmitted: .uses(.integer(999))),
            .loci, .level, .seed,
        ])

    /// Draws the samples.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The statistic, size, draws, loci, level and seed.
    ///   - context: Told the progress.
    /// - Returns: A table with a row per population.
    /// - Throws: A `RequestProblem` if nothing can be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let statistic = arguments.text("statistic").flatMap(DiversityType.init(rawValue:)) ?? .Ae
        let draws = arguments.integer("draws"), size = arguments.integer("size")
        guard let result = StrataRarefactionAnalysis(
            dataset: input, level: arguments.level(in: input), loci: input.locusIndices(arguments.list("loci")),
            statistics: [statistic], size: size > 0 ? size : nil, dropsMissingLoci: true
        )?.run(options: AnalysisOptions(iterations: draws, seed: arguments.seed), progress: { done in
            context.shouldContinue(done, of: draws)
        }), let table = result.summaryTable(for: statistic) else {
            throw RequestProblem("Rarefaction can’t be run on these genotypes.")
        }
        return CapabilityOutput(ResultDocument("Rarefaction", [.table(ResultTable(
            table, headers: ["stratum": "population"], order: ["stratum", "observed", "estimate", "low", "high"],
            caption: "\(statistic.name) averaged over loci: as observed, and the mean and 95% interval over "
                     + "the draws."))],
            report: result.report))
    }
}
