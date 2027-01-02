//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FilterPopulationsCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Keeps or removes populations by location or sample size.
public enum FilterPopulationsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "filter_populations", title: "Filter populations",
        summary: "Makes a new dataset by keeping or removing the populations that meet one condition on latitude, "
            + "longitude, sample size or another number the populations have. For two conditions, filter the new "
            + "dataset again.",
        isNotFor: "Populations chosen by name: use select_populations. By region or other group: use select_groups.",
        synonyms: ["subset", "exclude", "only use", "get rid of", "drop small populations"],
        example: "Keep populations north of 33 degrees", accepts: .genotypes,
        requirements: [DataRequirement(2, .populations)],
        parameters: [
            ParameterDescription("action", "What happens to the populations that meet the condition. “Drop populations "
                                 + "with fewer than 20” is remove, individuals, less_than, 20.", .choice([
                ParameterChoice("keep", "Keep them and remove the rest", synonyms: ["only", "include"]),
                ParameterChoice("remove", "Remove them and keep the rest", synonyms: ["drop", "exclude", "discard"]),
            ])),
            ParameterDescription("quantity", "What the condition is on.", .choiceOrName([
                ParameterChoice("latitude", "Mean latitude; north is greater"),
                ParameterChoice("longitude", "Mean longitude; east is greater, and west of Greenwich is negative"),
                ParameterChoice("individuals", "Adults sampled", synonyms: ["N", "sample size", "samples"]),
            ], .populationNumbers)),
            ParameterDescription("comparison", "How the quantity compares with the value.", .choice([
                ParameterChoice("greater_than", "Greater than", synonyms: [">", "above", "north of", "east of"]),
                ParameterChoice("at_least", "At least", synonyms: [">=", "≥"]),
                ParameterChoice("less_than", "Less than",
                                synonyms: ["<", "below", "fewer than", "south of", "west of"]),
                ParameterChoice("at_most", "At most", synonyms: ["<=", "≤"]),
                ParameterChoice("equal_to", "Exactly", synonyms: ["=", "==", "is"]),
            ])),
            ParameterDescription("value", "The value, in decimal degrees, individuals or the number’s own units.",
                                 .number(-.greatestFiniteMagnitude ... .greatestFiniteMagnitude)),
        ], makes: .genotypes)

    /// Filters the populations.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The condition.
    ///   - context: The dataset's name.
    /// - Returns: The new dataset.
    /// - Throws: A `RequestProblem` if every population or none would be left.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let options = DiversityPlotOptions(dataset: input), all = options.populations
        let calculator = DiversityPlotCalculator(dataset: input, options: options, response: .He)
        let quantity = arguments.text("quantity") ?? "", limit = arguments.number("value") ?? 0
        let removes = arguments.text("action") == "remove"
        var unknown: [String] = []
        let kept = all.filter { population in
            let value: Double? = switch quantity {
            case "latitude": calculator.predictorValue(.latitude, for: population)
            case "longitude": calculator.predictorValue(.longitude, for: population)
            case "individuals": Double(population.ordinals.count)
            default: input.attributes[population.name]?.numbers[quantity]
            }
            guard let value else {
                unknown.append(population.name)
                return false
            }
            let isMet = switch arguments.text("comparison") {
            case "greater_than": value > limit
            case "at_least": value >= limit
            case "less_than": value < limit
            case "equal_to": value == limit
            default: value <= limit
            }
            return isMet != removes
        }
        let words = (arguments.text("comparison") ?? "").replacingOccurrences(of: "_", with: " ")
        let condition = "\(quantity) \(words) \(ParameterValue.number(limit).description)"
        return try PopulationSelection.output(
            input, keeping: kept, of: all, name: "\(context.datasetName): \(removes ? "without " : "")\(condition)",
            notes: unknown.isEmpty ? []
                : [.result("Removed because they have no \(quantity): \(unknown.joined(separator: ", ")).")])
    }
}
