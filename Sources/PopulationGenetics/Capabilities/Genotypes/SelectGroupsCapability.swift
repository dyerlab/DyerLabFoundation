//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SelectGroupsCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Keeps or removes everyone in some groups, such as a region, a species or a watershed.
///
/// The larger strata are facts about individuals, so a population with two species is divided between them.
public enum SelectGroupsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "select_groups", title: "Select groups",
        summary: "Makes a new dataset by keeping or removing everyone in one or more groups, such as a region, "
            + "species, cluster or watershed.",
        isNotFor: "Choosing single populations by name: use select_populations. By a number: use filter_populations.",
        synonyms: ["subset by region", "exclude a cluster"], example: "Keep populations where Cluster is SON-B",
        accepts: .genotypes, requirements: [DataRequirement(2, .populations), DataRequirement(1, .populationGroupings)],
        parameters: [
            ParameterDescription("action", "What happens to those in the groups.", .choice([
                ParameterChoice("keep", "Keep them and remove the rest", synonyms: ["only", "include"]),
                ParameterChoice("remove", "Remove them and keep the rest", synonyms: ["drop", "exclude", "without"]),
            ])),
            ParameterDescription("grouping", "What they are grouped by.", .names(.populationGroupings)),
            ParameterDescription("groups", "The groups, which must be of that grouping.", .names(.populationGroups),
                                 allowsSeveral: true),
        ], makes: .genotypes)

    /// Selects the populations.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The groups, and whether to keep them.
    ///   - context: The dataset's name.
    /// - Returns: The new dataset.
    /// - Throws: A `RequestProblem` if a group isn't of the grouping, or every population or none would be left.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let grouping = arguments.text("grouping") ?? "", named = arguments.list("groups") ?? []
        let removes = arguments.text("action") == "remove", known = input.populationGroups(in: grouping)
        if let stranger = named.first(where: { !known.contains($0) }) {
            throw RequestProblem(parameter: "groups", "“\(stranger)” isn’t a \(grouping). These are: "
                                 + "\(known.prefix(60).joined(separator: ", ")).", missingName: stranger)
        }
        let populations = DiversityPlotOptions(dataset: input).populations
        var unknown = 0, partial: [String] = [], names: [String] = [], adults: [Int] = []
        for population in populations {
            let kept = population.ordinals.filter { ordinal in
                guard let group = input.group(ofIndividualAt: ordinal, in: grouping) else {
                    unknown += 1
                    return false
                }
                return named.contains(group) != removes
            }
            guard !kept.isEmpty else { continue }
            names.append(population.name)
            adults += kept
            if kept.count < population.ordinals.count {
                partial.append("\(population.name) (\(kept.count.reportText) of "
                               + "\(population.ordinals.count.reportText))")
            }
        }
        let total = populations.reduce(0) { $0 + $1.ordinals.count }
        guard !adults.isEmpty else { throw RequestProblem("No one would be left, so no dataset was made.") }
        guard adults.count < total else {
            throw RequestProblem("All \(total.reportText) adults would be kept, so no dataset was made.")
        }
        return CapabilityOutput(
            ResultDocument("New dataset", [
                .text("\(names.count.reportText) of \(populations.count.reportText) populations and "
                      + "\(adults.count.reportText) of \(total.reportText) adults kept: "
                      + "\(names.joined(separator: ", "))."),
            ], notes: [
                partial.isEmpty ? nil : .result("Populations with only some of their adults in the groups: "
                                                + "\(partial.joined(separator: ", "))."),
                unknown == 0 ? nil : .result("\(unknown.reportText) adults were removed because they have no "
                                            + "\(grouping)."),
            ].compactMap(\.self)),
            dataset: DerivedDataset(
                name: "\(context.datasetName): \(removes ? "without " : "")"
                    + "\(grouping) \(named.joined(separator: ", "))",
                content: input.subset(adults: Set(adults))))
    }
}
