//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticIsolationCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Tests genetic distance against geographic separation.
public enum GeneticIsolationCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "genetic_isolation", title: "Isolation by distance",
        summary: "Are populations farther apart more genetically different? A Mantel test of genetic distance against "
            + "geographic distance, or against the difference in latitude or longitude, with a scatter plot.",
        isNotFor: "Diversity within populations along a gradient: use genetic_diversity with by: latitude.",
        synonyms: ["IBD", "Mantel test", "isolation by graph distance", "IBGD"],
        example: "Are populations farther apart more genetically different?", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(3, .locatedPopulations)],
        parameters: [
            ParameterDescription("measure", "The genetic distance.", .choice([
                ParameterChoice("phi_st", "Pairwise Φ_ST, as Φ_ST / (1 − Φ_ST) (Rousset)",
                                synonyms: ["Fst", "PhiST", "Rousset"]),
                ParameterChoice("nei", "Nei’s distance", synonyms: ["Nei"]),
                ParameterChoice("cavalli", "Cavalli-Sforza chord distance", synonyms: ["Cavalli-Sforza"]),
                ParameterChoice("dps", "Shared-allele distance"), ParameterChoice("euclidean", "Euclidean distance"),
                ParameterChoice("cgd", "Conditional genetic distance", synonyms: ["cGD"]),
                ParameterChoice("dcgd", "Directional conditional genetic distance; needs an axis", synonyms: ["dcGD"]),
            ]), whenOmitted: .uses(.text("phi_st"))),
            ParameterDescription("against", "What genetic distance is tested against.", .choice([
                ParameterChoice("distance", "Great-circle distance in km", synonyms: ["km", "geographic distance"]),
                ParameterChoice("latitude", "Difference in latitude"),
                ParameterChoice("longitude", "Difference in longitude"),
            ]), whenOmitted: .uses(.text("distance"))),
            ParameterDescription("log_distance", "Whether to take the logarithm of the separation.", .flag,
                                 whenOmitted: .uses(.flag(false))),
            .level, .permutations(default: IBDSpec.defaultPermutations), .seed,
        ])

    /// Runs the test.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The distances, permutations and seed.
    ///   - context: Told the progress.
    /// - Returns: The test and a scatter plot.
    /// - Throws: A `RequestProblem` saying why the test can't be run.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let measure = arguments.text("measure").flatMap(DistanceSpec.Measure.init(rawValue:)) ?? .phiST
        let count = arguments.integer("permutations")
        let axis = arguments.text("against").flatMap(IBDSpec.Axis.Source.init(rawValue:))
            .map { IBDSpec.Axis(source: $0) }
        let spec = IBDSpec(genetic: DistanceSpec(measure: measure, level: arguments.level(in: input)),
                           logSeparation: arguments.flag("log_distance"), axis: axis, permutations: count,
                           seed: arguments.seed)
        let analysis: IBDAnalysis
        do { analysis = try IBDAnalysis(spec: spec, dataset: input) } catch {
            throw RequestProblem(error.localizedDescription)
        }
        guard let result = analysis.run(observing: { done, _ in context.shouldContinue(done, of: count) }) else {
            throw RequestProblem("The Mantel test can’t be computed from these distances.")
        }
        var rows: [(name: String, value: Double?)] = [
            ("r", result.outcome.r), ("P", count > 0 ? result.outcome.pValue : nil),
            ("pairs", Double(result.outcome.pairCount)), ("slope", result.outcome.line?.slope),
            ("intercept", result.outcome.line?.intercept),
        ]
        if let directional = result.directional { rows.append(("ΔR² (direction)", directional.result.deltaR2)) }
        return CapabilityOutput(ResultDocument(result.title, [
            .table(ResultTable(statistics: rows, caption: count > 0
                               ? "P is one-sided, for a positive correlation." : "Not tested.")),
            .pairwise(result.scatter, caption: ""),
        ], report: result.report))
    }
}
