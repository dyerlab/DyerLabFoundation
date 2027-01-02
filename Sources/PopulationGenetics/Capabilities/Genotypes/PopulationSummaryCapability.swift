//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationSummaryCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Describes the populations sampled.
public enum PopulationSummaryCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "population_summary", title: "Population summary",
        summary: "The adults sampled in each population, their mean coordinates and how complete their genotypes are.",
        isNotFor: "What the loci are like: use locus_summary.",
        synonyms: ["sample sizes", "where samples were collected", "sampling"], example: "Summarize the populations",
        accepts: .genotypes, requirements: [DataRequirement(1, .populations)],
        parameters: [
            ParameterDescription("output", "A table of everything, or a plot of the number of adults.", .choice([
                ParameterChoice("table", "Table"),
                ParameterChoice("plot", "Plot of the number of adults, N", synonyms: ["chart", "bars", "bar chart"]),
            ]), whenOmitted: .uses(.text("table"))),
            ParameterDescription("by", "What each row or point is.", .choiceOrName([
                ParameterChoice("population", "Population", synonyms: ["site", "populations", "sites"]),
                ParameterChoice("latitude", "Populations against latitude"),
                ParameterChoice("longitude", "Populations against longitude"),
            ], .populationGroupings), whenOmitted: .uses(.text("population"))),
        ])

    /// Describes the populations.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The form, and what to count by.
    ///   - context: The dataset's name.
    /// - Returns: A table with a row per population or group, or a plot of their numbers of adults.
    /// - Throws: A `RequestProblem` if there are no coordinates to plot against.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let options = DiversityPlotOptions(dataset: input)
        let calculator = DiversityPlotCalculator(dataset: input, options: options, response: .He)
        let populations = options.populations
        let by = arguments.text("by") ?? "population", isPlot = arguments.text("output") == "plot"
        if by == "latitude" || by == "longitude", isPlot {
            return try scatter(populations, against: by == "latitude" ? .latitude : .longitude, calculator)
        }
        if !["population", "latitude", "longitude"].contains(by) {
            return groups(in: by, isPlot: isPlot, input)
        }
        if isPlot { return bars(populations.map(\.name), populations.map(\.ordinals.count), by: by) }
        let table = ResultTable([
            FigureColumn(name: "population", values: .text(populations.map(\.name))),
            FigureColumn(name: "N", values: .numbers(populations.map { Double($0.ordinals.count) })),
            FigureColumn(name: "latitude", values: .numbers(populations.map {
                calculator.predictorValue(.latitude, for: $0)
            })),
            FigureColumn(name: "longitude", values: .numbers(populations.map {
                calculator.predictorValue(.longitude, for: $0)
            })),
            FigureColumn(name: "genotyped (%)", values: .numbers(populations.map { population in
                let cells = population.ordinals.count * input.matrix.locusCount
                let found = input.matrix.columns.reduce(0) { total, column in
                    total + population.ordinals.count { !column.isEmpty(at: $0) }
                }
                return cells > 0 ? 100 * Double(found) / Double(cells) : nil
            })),
        ] + input.attributeColumns(for: populations.map(\.name)), caption: "Adults in each population, their mean "
            + "coordinates in decimal degrees, and the percentage of their genotypes that aren’t missing.")
        return CapabilityOutput(ResultDocument("Populations", [.table(table)]))
    }

    /// The adults in each group of a larger stratum, or of text the populations were decorated with.
    private static func groups(in grouping: String, isPlot: Bool, _ input: ImportedDataset) -> CapabilityOutput {
        let names = input.populationGroups(in: grouping)
        let members = Dictionary(grouping: input.adultOrdinals) { input.group(ofIndividualAt: $0, in: grouping) ?? "" }
        let counts = names.map { members[$0]?.count ?? 0 }
        let unknown = members[""]?.count ?? 0
        var output = isPlot ? bars(names, counts, by: grouping) : CapabilityOutput(ResultDocument("Populations", [
            .table(ResultTable([FigureColumn(name: grouping, values: .text(names)),
                                FigureColumn(name: "N", values: .numbers(counts.map(Double.init)))],
                               caption: "Adults in each \(grouping).")),
        ]))
        if unknown > 0 { output.result.notes.append(.result("\(unknown.reportText) adults have no \(grouping).")) }
        return output
    }

    /// The sample sizes as bars.
    private static func bars(_ names: [String], _ counts: [Int], by grouping: String) -> CapabilityOutput {
        CapabilityOutput(ResultDocument("Sample sizes", [.plot(ResultPlot(ResultTable([
            FigureColumn(name: grouping, role: .x, values: .text(names)),
            FigureColumn(name: "N", role: .y, values: .numbers(counts.map(Double.init))),
        ], caption: "Adults in each \(grouping)."), form: .bars, xLabel: grouping, yLabel: "N"))]))
    }

    /// The sample sizes against latitude or longitude.
    private static func scatter(_ populations: [DiversityPlotOptions.Group], against axis: DiversityPlotSpec.Predictor,
                                _ calculator: DiversityPlotCalculator) throws -> CapabilityOutput {
        let located = populations.compactMap { population in
            calculator.predictorValue(axis, for: population).map { (population, $0) }
        }
        guard !located.isEmpty else { throw RequestProblem(parameter: "by", "This dataset has no coordinates.") }
        let missing = populations.count - located.count
        return CapabilityOutput(ResultDocument("Sample sizes", [.plot(ResultPlot(ResultTable([
            FigureColumn(name: "population", values: .text(located.map(\.0.name))),
            FigureColumn(name: axis.rawValue, role: .x, values: .numbers(located.map(\.1))),
            FigureColumn(name: "N", role: .y, values: .numbers(located.map { Double($0.0.ordinals.count) })),
        ], caption: "Adults in each population, at its mean coordinates."), form: .scatter,
            xLabel: "\(axis.title) (decimal degrees)", yLabel: "N"))],
            notes: missing == 0 ? [] : [.result("\(missing.reportText) of the populations aren’t shown because they "
                                                + "have no coordinates.")]))
    }
}
