//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationMapCapability.swift
//  PopulationGenetics
//
//  Draws the populations on a map.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Draws the populations on a map, sized by one of their properties.
public enum PopulationMapCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "population_map", title: "Population map",
        summary: "Draws the populations on a map at their mean coordinates, with circles sized by sample size, a "
            + "diversity statistic or another number the populations have.",
        isNotFor: "A population graph: use graph_map on the graph. How diversity changes with latitude: use "
            + "genetic_diversity.",
        synonyms: ["map", "where the populations are", "sampling locations", "study area"],
        example: "Map the populations sized by He", accepts: .genotypes,
        requirements: [DataRequirement(1, .locatedPopulations)],
        parameters: [ParameterDescription("size", "What the circles’ sizes show.", .choiceOrName([
            ParameterChoice("individuals", "Adults sampled", synonyms: ["N", "sample size", "samples"]),
        ] + DiversityType.capabilityChoices, .populationNumbers), whenOmitted: .means("all the same"))])

    /// Draws the map.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: What the sizes show.
    ///   - context: The dataset's name.
    /// - Returns: A map.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let size = arguments.text("size"), statistic = size.flatMap(DiversityType.init(rawValue:))
        let options = DiversityPlotOptions(dataset: input)
        let calculator = DiversityPlotCalculator(dataset: input, options: options, response: statistic ?? .He)
        var places: [ResultMap.Place] = [], unlocated: [String] = []
        for population in options.populations {
            guard let latitude = calculator.predictorValue(.latitude, for: population),
                  let longitude = calculator.predictorValue(.longitude, for: population) else {
                unlocated.append(population.name)
                continue
            }
            let value: Double? = switch size {
            case nil: nil
            case "individuals": Double(population.ordinals.count)
            case let name? where statistic == nil: input.attributes[population.name]?.numbers[name]
            default: calculator.groupValue(population, locus: nil)
            }
            places.append(ResultMap.Place(population.name, latitude: latitude, longitude: longitude, size: value))
        }
        let meaning = statistic.map { "\($0.rawValue), \($0.name.lowercased()), averaged over loci" }
            ?? (size == "individuals" ? "the number of adults sampled" : size)
        let map = ResultMap(places, sizeName: size, caption: ResultMap.caption(
            "Populations are at the mean coordinates of their adults", size: meaning))
        return CapabilityOutput(ResultDocument("Map of \(context.datasetName)", [.map(map)],
                                               notes: map.notes(unlocated: unlocated)))
    }
}
