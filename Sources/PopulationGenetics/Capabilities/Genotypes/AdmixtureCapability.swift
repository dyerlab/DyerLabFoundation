//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Estimates ancestry proportions.
public enum AdmixtureCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "admixture", title: "Admixture",
        summary: "Estimates each individual’s ancestry from K genetic clusters by maximum likelihood, without using "
            + "the populations.",
        isNotFor: "Assigning individuals to the populations sampled: use assignment. STRUCTURE itself, whose Bayesian "
            + "estimates differ.",
        synonyms: ["ancestry", "clustering", "K clusters", "STRUCTURE-like"], example: "Find 3 genetic clusters",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(2, .adults)],
        parameters: [
            ParameterDescription("clusters", "K, the number of clusters. It isn’t chosen for you.", .integer(1...20)),
            ParameterDescription("starts", "Random starts, of which the best is kept.", .integer(1...100),
                                 whenOmitted: .uses(.integer(10))),
            .seed,
        ])

    /// Estimates the proportions.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The clusters, starts and seed.
    ///   - context: The dataset's name.
    /// - Returns: Mean ancestry by population, and each individual's.
    /// - Throws: A `RequestProblem` if nothing can be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let adults = input.adultOrdinals, k = arguments.integer("clusters")
        let method = AdmixtureMethod.expectationMaximization(starts: arguments.integer("starts"))
        guard let run = AdmixtureAnalysis(matrix: input.matrix.subset(individuals: adults), clusters: k,
                                          method: method)?
            .perform(options: AnalysisOptions(iterations: 0, seed: arguments.seed)) else {
            throw RequestProblem("Ancestry can’t be estimated from these genotypes.")
        }
        let proportions = run.outcome.proportions
        let populations = adults.map { input.populationName(at: $0) }
        func clusters(_ value: (Int) -> [Double?]) -> [FigureColumn] {
            (0..<k).map { FigureColumn(name: "cluster \($0 + 1)", values: .numbers(value($0))) }
        }
        var blocks: [ResultDocument.Block] = [
            .text("Log-likelihood \(ResultTable.text(run.outcome.logLikelihood)) with K = \(k).")
        ]
        let groups = DiversityPlotOptions(dataset: input).populations.map(\.name)
        if !groups.isEmpty {
            blocks.append(.table(ResultTable([FigureColumn(name: "population", values: .text(groups))] + clusters { c in
                groups.map { group in
                    let values = populations.indices.filter { populations[$0] == group }
                        .compactMap { proportions[$0]?[c] }
                    return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
                }
            }, caption: "Mean ancestry in each population. The clusters’ numbering is arbitrary.")))
        }
        blocks.append(.table(ResultTable([
            FigureColumn(name: "individual", values: .text(adults.map { input.matrix.individuals[$0].name })),
            FigureColumn(name: "population", values: .text(populations)),
        ] + clusters { c in proportions.map { $0?[c] } }, caption: "Each individual’s ancestry.")))
        return CapabilityOutput(ResultDocument("Admixture", blocks, report: run.report))
    }
}
