//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AlleleFrequencyCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Tabulates allele frequencies.
public enum AlleleFrequencyCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "allele_frequencies", title: "Allele frequencies",
        summary: "The count and frequency of every allele at chosen loci, over all adults or in each population.",
        synonyms: ["allele counts", "allele table"], example: "Show the allele frequencies at LTRS by population",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci)],
        parameters: [
            ParameterDescription("loci", "The loci to tabulate.", .names(.loci), allowsSeveral: true),
            ParameterDescription("by", "Whether to pool the adults or separate the populations.", .choice([
                ParameterChoice("all", "All adults together", synonyms: ["overall", "pooled"]),
                ParameterChoice("population", "Each population", synonyms: ["populations", "site"]),
            ]), whenOmitted: .uses(.text("all"))),
        ])

    /// Tabulates the frequencies.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The loci and grouping.
    ///   - context: The dataset's name.
    /// - Returns: A table with a row per allele.
    /// - Throws: A `RequestProblem` if there are no populations to separate.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let isSeparate = arguments.text("by") == "population"
        let groups = isSeparate ? DiversityPlotOptions(dataset: input).populations
            : [DiversityPlotOptions.Group(name: "all", ordinals: input.adultOrdinals)]
        guard !groups.isEmpty else { throw RequestProblem(parameter: "by", "This dataset has no populations.") }
        var rows: [(locus: String, group: String, allele: String, count: Double, frequency: Double)] = []
        for locus in input.locusIndices(arguments.list("loci")) {
            let codebook = input.matrix.columns[locus].codebook
            for group in groups {
                let found = input.matrix.frequencies(atLocus: locus, over: group.ordinals)
                rows += found.observedAlleleIndices.map {
                    (input.matrix.loci[locus].name, group.name, codebook.label(for: $0), found.count(forIndex: $0),
                     found.frequency(forIndex: $0))
                }
            }
        }
        let table = ResultTable([FigureColumn(name: "locus", values: .text(rows.map(\.locus)))]
            + (isSeparate ? [FigureColumn(name: "population", values: .text(rows.map(\.group)))] : []) + [
                FigureColumn(name: "allele", values: .text(rows.map(\.allele))),
                FigureColumn(name: "count", values: .numbers(rows.map(\.count))),
                FigureColumn(name: "frequency", values: .numbers(rows.map(\.frequency))),
            ], caption: "Counts of gene copies among adults; missing genotypes aren’t counted, nor alleles that are "
                + "absent.")
        return CapabilityOutput(ResultDocument("Allele frequencies", [.table(table)]))
    }
}
