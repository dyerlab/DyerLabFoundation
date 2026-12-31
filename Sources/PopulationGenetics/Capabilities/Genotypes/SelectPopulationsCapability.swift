//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SelectPopulationsCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Keeps or removes populations by name.
public enum SelectPopulationsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "select_populations", title: "Select populations",
        summary: "Makes a new dataset by keeping or removing populations by name.",
        isNotFor: "Choosing by latitude, longitude or sample size: use filter_populations. By region, cluster "
            + "or other group: use select_groups.",
        synonyms: ["subset by name", "exclude a population"], example: "Leave out population 32",
        accepts: .genotypes, requirements: [DataRequirement(2, .populations)],
        parameters: [
            ParameterDescription("action", "What happens to the named populations.", .choice([
                ParameterChoice("keep", "Keep them and remove the rest", synonyms: ["only", "include"]),
                ParameterChoice("remove", "Remove them and keep the rest", synonyms: ["drop", "exclude", "without"]),
            ])),
            ParameterDescription("populations", "The populations.", .names(.populations), allowsSeveral: true),
        ], makes: .genotypes)

    /// Selects the populations.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The populations, and whether to keep them.
    ///   - context: The dataset's name.
    /// - Returns: The new dataset.
    /// - Throws: A `RequestProblem` if every population or none would be left.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let all = DiversityPlotOptions(dataset: input).populations
        let named = arguments.list("populations") ?? [], removes = arguments.text("action") == "remove"
        return try PopulationSelection.output(
            input, keeping: all.filter { named.contains($0.name) != removes }, of: all,
            name: "\(context.datasetName): \(removes ? "without" : "only") \(named.joined(separator: ", "))")
    }
}
