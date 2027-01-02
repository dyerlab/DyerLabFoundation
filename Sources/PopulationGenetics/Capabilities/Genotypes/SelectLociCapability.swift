//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SelectLociCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Keeps or removes loci by name.
public enum SelectLociCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "select_loci", title: "Select loci",
        summary: "Makes a new dataset by keeping or removing loci by name, so that any analysis can use only "
            + "some loci.",
        synonyms: ["subset markers", "drop a locus", "exclude markers"], example: "Drop the locus LTRS",
        accepts: .genotypes, requirements: [DataRequirement(2, .loci)],
        parameters: [
            ParameterDescription("action", "What happens to the named loci.", .choice([
                ParameterChoice("keep", "Keep them and remove the rest", synonyms: ["only", "include"]),
                ParameterChoice("remove", "Remove them and keep the rest", synonyms: ["drop", "exclude", "without"]),
            ])),
            ParameterDescription("loci", "The loci.", .names(.loci), allowsSeveral: true),
        ], makes: .genotypes)

    /// Selects the loci.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The loci, and whether to keep them.
    ///   - context: The dataset's name.
    /// - Returns: The new dataset.
    /// - Throws: A `RequestProblem` if every locus or none would be left.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let named = arguments.list("loci") ?? [], removes = arguments.text("action") == "remove"
        let loci = input.matrix.loci
        let kept = loci.indices.filter { named.contains(loci[$0].name) != removes }
        guard !kept.isEmpty, kept.count < loci.count else {
            throw RequestProblem("\(kept.isEmpty ? "No" : "Every") locus would be left, so no dataset was made.")
        }
        return CapabilityOutput(ResultDocument("New dataset", [
            .text("\(kept.count.reportText) of \(loci.count.reportText) loci kept: "
                  + "\(kept.map { loci[$0].name }.joined(separator: ", "))."),
        ]), dataset: DerivedDataset(name: "\(context.datasetName): \(removes ? "without" : "only") "
                                    + named.joined(separator: ", "), content: input.subset(loci: kept)))
    }
}
