//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AMOVACapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Partitions genetic variance among and within populations.
public enum AMOVACapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "amova", title: "Differentiation (AMOVA)",
        summary: "How different populations are overall: a variance-components table with one multilocus statistic "
            + "and its permutation test. The statistic is Φ_ST by default; when the request says Fst, set statistic "
            + "to theta, Weir & Cockerham’s Fst.",
        isNotFor: "Gst, G′st, Dest or a value for each locus: use differentiation_by_locus. Distances between pairs of "
            + "populations: use genetic_distances.",
        synonyms: ["structure", "divergence", "variance components", "population differentiation"],
        example: "Test differentiation among populations", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(2, .populations)],
        parameters: [
            ParameterDescription("statistic", "The statistic: phi_st unless the user names Fst or theta.", .choice([
                ParameterChoice("phi_st", "Φ_ST from gene copies", synonyms: ["PhiST", "Phi", "ΦST"]),
                ParameterChoice("phi_st_genotypes", "Φ_ST from genotypes (Smouse & Peakall)"),
                ParameterChoice("theta", "Weir & Cockerham’s θ", synonyms: ["Fst", "Weir and Cockerham"]),
            ]), whenOmitted: .uses(.text("phi_st"))),
            .level, .permutations(default: StructureSpec.defaultPermutations), .seed,
        ])

    /// Partitions the variance.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The statistic, level, permutations and seed.
    ///   - context: Told the progress.
    /// - Returns: The table and report.
    /// - Throws: A `RequestProblem` if nothing can be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let statistic: StructureSpec.Statistic = switch arguments.text("statistic") {
        case "theta": .theta
        case "phi_st_genotypes": .phiGenotypes
        default: .phiGeneCopies
        }
        return try structure(StructureSpec(statistic: statistic, level: arguments.level(in: input),
                                           permutations: arguments.integer("permutations"), seed: arguments.seed),
                             "Differentiation", input, context)
    }

    /// Runs a structure analysis and writes it up.
    static func structure(_ spec: StructureSpec, _ title: String, _ input: ImportedDataset,
                          _ context: CapabilityContext) throws -> CapabilityOutput {
        let result = try result(spec, input, context)
        return CapabilityOutput(ResultDocument(title, [
            .table(ResultTable(result.dataTable, headers: StructureResult.columnHeaders, caption: result.legend)),
        ], report: result.report))
    }

    /// Runs a structure analysis, telling its progress.
    static func result(_ spec: StructureSpec, _ input: ImportedDataset, _ context: CapabilityContext) throws
        -> StructureResult {
        guard let result = StructureAnalysis(spec: spec, dataset: input)?.run(progress: { done in
            context.shouldContinue(done, of: spec.permutations)
        }) else { throw RequestProblem("Differentiation can’t be estimated from these genotypes.") }
        return result
    }
}
