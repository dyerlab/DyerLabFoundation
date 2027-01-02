//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticDistanceCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Measures distances between populations or individuals.
public enum GeneticDistanceCapability: Capability {

    /// The measures on offer, with the other names people use for them.
    private static let measures: [ParameterChoice] = DistanceSpec.Measure.allCases.map { measure in
        let synonyms: [String] = switch measure {
        case .greatCircle: ["geographic distance", "km", "kilometres", "physical distance"]
        case .nei: ["Nei", "Nei's genetic distance"]
        case .cavalli: ["Cavalli-Sforza", "chord distance"]
        case .dps: ["shared alleles", "Dps"]
        case .bray: ["Bray"]
        case .phiST: ["pairwise Fst", "pairwise PhiST", "PhiST"]
        case .cgd: ["cGD"]
        case .dcgd: ["dcGD", "directional cGD"]
        case .amova, .euclidean: []
        }
        return ParameterChoice(measure.rawValue, measure.title, synonyms: synonyms)
    }

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "genetic_distance", title: "Genetic distance",
        summary: "How far apart is each pair of populations, or of individuals? A matrix of genetic or great-circle "
            + "distances, as a new distance-matrix dataset.",
        isNotFor: "Testing distance against geography.",
        synonyms: ["distance matrix", "pairwise Fst", "Nei's distance"],
        example: "Compute Nei’s distance between populations", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(2, .adults)],
        parameters: [
            ParameterDescription("measure", "The distance. amova and bray are between individuals; great_circle is in "
                                 + "kilometres; dcgd is directed, read from row to column.", .choice(measures)),
            ParameterDescription("among", "What the distances are between.", .choice([
                ParameterChoice("populations", "Populations", synonyms: ["population", "sites"]),
                ParameterChoice("individuals", "Individuals", synonyms: ["individual", "samples"]),
            ]), whenOmitted: .means("populations, or individuals for amova and bray")),
            .level,
        ], makes: .table)

    /// Measures the distances.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The measure and units.
    ///   - context: The dataset's name.
    /// - Returns: A summary, and the matrix as a dataset.
    /// - Throws: A `RequestProblem` if the measure isn't defined between those units.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        guard let measure = arguments.text("measure").flatMap(DistanceSpec.Measure.init(rawValue:)) else {
            throw RequestProblem(parameter: "measure", "Give a measure.")
        }
        let isAmongIndividuals = arguments.text("among").map { $0 == "individuals" } ?? !measure.isAmongStrata
        guard isAmongIndividuals ? measure.isAmongIndividuals : measure.isAmongStrata else {
            throw RequestProblem(parameter: "among", "\(measure.title) isn’t defined between "
                                 + "\(isAmongIndividuals ? "individuals" : "populations").")
        }
        let level = isAmongIndividuals ? DistanceSpec.individualsLevel : arguments.level(in: input)
        guard !level.isEmpty else { throw RequestProblem("This dataset has no populations.") }
        if isAmongIndividuals, input.adultOrdinals.count > DistanceMatrixReport.maximumSize {
            throw DistanceMatrixReport.tooLarge(input.adultOrdinals.count)
        }
        let spec = DistanceSpec(measure: measure, level: level)
        guard let result = DistanceAnalysis(spec: spec, dataset: input)?.run() else {
            throw RequestProblem("\(measure.title) can’t be computed: too few "
                                 + (measure.isGenetic ? "units have genotypes" : "units have coordinates")
                                 + (measure.isGraphBased ? " for a population graph." : "."))
        }
        let omitted: [ResultNote] = result.omitted.isEmpty ? []
            : [.method("Left out (\(result.omissionReason)): \(result.omitted.joined(separator: ", ")).")]
        var names = result.matrix.groupNames
        if Set(names).count < names.count { names = names.enumerated().map { "\($0 + 1): \($1)" } }
        return try DistanceMatrixReport.output(title: result.name, names: names, values: result.values,
                                               description: result.methods,
                                               dataset: "\(context.datasetName): \(result.name)",
                                               notes: omitted)
    }
}
