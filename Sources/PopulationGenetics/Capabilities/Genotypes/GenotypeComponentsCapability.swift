//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeComponentsCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Finds the principal components of genotypes.
public enum GenotypeComponentsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "genotype_principal_components", title: "Genotype principal components",
        summary: "Principal component analysis of individuals’ genotypes, coded as counts of each allele.",
        synonyms: ["genetic PCA", "PCA of genotypes", "ordination of individuals"],
        example: "Run a PCA on the genotypes",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci), DataRequirement(3, .adults)],
        parameters: [ParameterDescription("components", "How many components to report.", .integer(1...20),
                                          whenOmitted: .uses(.integer(2)))])

    /// Finds the components.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The number of components.
    ///   - context: The dataset's name.
    /// - Returns: Variance explained, scores and a plot.
    /// - Throws: A `RequestProblem` if the decomposition fails.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let adults = input.adultOrdinals
        guard let pca = PRComp(input.matrix.subset(individuals: adults).multivariateMatrix()) else {
            throw RequestProblem("The decomposition failed.")
        }
        let report = PrincipalComponentsReport(
            sdev: pca.sdev, rotation: nil, scores: pca.x, variables: [],
            units: adults.map { input.matrix.individuals[$0].name },
            grouping: FigureColumn(name: "population", values: .text(adults.map { input.populationName(at: $0) })))
        return CapabilityOutput(ResultDocument(
            "Genotype principal components", report.blocks(arguments.integer("components")),
            notes: [.method("Allele counts are centred, not scaled. A component’s sign is arbitrary.")]))
    }
}
