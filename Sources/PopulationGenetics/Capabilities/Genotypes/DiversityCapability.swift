//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Estimates genetic diversity across loci, within populations or larger groups, or at each locus.
public enum DiversityCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "genetic_diversity", title: "Genetic diversity",
        summary: "How much genetic variation is there? Heterozygosity, alleles and inbreeding. Gives the distribution "
            + "of values across loci unless by names a partition, such as populations; also along contigs, or against "
            + "latitude, longitude or sample size.",
        isNotFor: "How different populations are from each other: use genetic_structure. Diversity "
            + "corrected for unequal sample sizes: use rarefaction. The number sampled, N, on its own: use "
            + "population_summary, or locus_summary for the number at each locus. Effective population size (Ne), "
            + "which no tool here estimates: Ae is the effective number of alleles.",
        synonyms: ["heterozygosity", "gene diversity", "allelic richness", "inbreeding", "polymorphism"],
        example: "Plot He by population", accepts: .genotypes, requirements: [DataRequirement(1, .loci)],
        parameters: [
            ParameterDescription("statistics", "What to estimate.", .choice(DiversityType.capabilityChoices),
                                 allowsSeveral: true, whenOmitted: .uses(.list(["A", "Ae", "Ho", "He"]))),
            ParameterDescription("by",
                                 "What each row or point is. Leave it out unless the request names one: “estimate "
                                 + "Ae” is none, “Ae by population” is population.", .choiceOrName([
                ParameterChoice("none", "No partition: the density across loci, from all adults together",
                                synonyms: ["all loci", "distribution", "density"]),
                ParameterChoice("population", "Population", synonyms: ["site", "populations", "sites"]),
                ParameterChoice("locus", "Every locus; over \(LocusValues.tableLimit) loci, with "
                                + "their density first", synonyms: ["loci", "marker", "markers"]),
                ParameterChoice("position", "Loci by their position on the contig",
                                synonyms: ["along the contig", "along the chromosome", "map position",
                                           "locus position"]),
                ParameterChoice("contig", "Loci grouped by contig, such as a chromosome or scaffold",
                                synonyms: ["contigs", "chromosomes", "scaffolds", "linkage group"]),
                ParameterChoice("population_and_locus", "Each locus in each population"),
                ParameterChoice("latitude", "Populations against latitude", synonyms: ["north to south"]),
                ParameterChoice("longitude", "Populations against longitude", synonyms: ["east to west"]),
                ParameterChoice("sample_size", "Populations against N, the number of adults the values are estimated "
                                + "from, as in He ~ N", synonyms: ["N", "sample size", "number of individuals"]),
            ], .populationGroupings), whenOmitted: .uses(.text("none"))),
            .loci,
            ParameterDescription("against",
                                 "Another statistic for the x-axis, only to relate two of them: “Fis ~ Ho” is "
                                 + "statistics Fis, against Ho. Each point is a locus, or a population or group if by "
                                 + "names one.", .choice(DiversityType.capabilityChoices), whenOmitted: .means("none")),
            ParameterDescription("output", "Whether to make a table or a plot. A plot by population, contig or another "
                                 + "partition is a violin of the values at each locus, with their mean.", .choice([
                ParameterChoice("table", "Table"),
                ParameterChoice("plot", "Plot", synonyms: ["chart", "figure", "graph", "violin"]),
                ParameterChoice("density", "How one value for each population, or other group in by, is spread among "
                                + "them, as in the distribution of Fis across populations",
                                synonyms: ["distribution", "distribution across populations"]),
                ParameterChoice("bars", "A bar for the mean of each group, only if means or bars are asked for",
                                synonyms: ["bar", "bar chart", "bar plot", "means", "mean"]),
            ]), whenOmitted: .means("plots across loci or positions, otherwise a table")),
        ])

    /// Estimates diversity.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The statistics, grouping, loci and form.
    ///   - context: The dataset's name.
    /// - Returns: A table, or a plot per statistic; across loci, both.
    /// - Throws: A `RequestProblem` if the grouping or plot isn't possible.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        var output = try estimate(input, arguments)
        if ((arguments.list("statistics") ?? []) + [arguments.text("against")]).contains("MAF"),
           let note = input.minorAlleleNote(loci: arguments.list("loci")) {
            output.result.notes.append(note)
        }
        return output
    }

    /// Estimates the statistics in the form asked for.
    private static func estimate(_ input: ImportedDataset, _ arguments: CapabilityArguments) throws
        -> CapabilityOutput {
        let dataset = arguments.list("loci") == nil ? input
            : input.subset(loci: input.locusIndices(arguments.list("loci")))
        let options = DiversityPlotOptions(dataset: dataset)
        let statistics = (arguments.list("statistics") ?? []).compactMap(DiversityType.init(rawValue:))
        let by = arguments.text("by") ?? "none", output = arguments.text("output")
        let axes = ["latitude", "longitude", "sample_size"]
        if let against = arguments.text("against").flatMap(DiversityType.init(rawValue:)) {
            return try relation(of: statistics, to: against, by: by, output: output, dataset: dataset, options: options)
        }
        guard output != "bars" || !(["none", "position", "population_and_locus"] + axes).contains(by) else {
            throw RequestProblem(parameter: "output", "Bars need groups to compare, such as by population.")
        }
        guard output != "density" || !(["position", "population_and_locus"] + axes).contains(by) else {
            throw RequestProblem(parameter: "output", "A density needs one value for each population, group or locus.")
        }
        if by == "none", output == "density" {
            return try acrossLoci(statistics, by: by, output: nil, dataset: dataset, options: options)
        }
        if ["none", "position", "contig"].contains(by) {
            return try acrossLoci(statistics, by: by, output: output, dataset: dataset, options: options)
        }
        let count = dataset.matrix.locusCount
        if by == "locus", output != "table", count > LocusValues.tableLimit || output == "density" {
            var whole = try acrossLoci(statistics, by: "none", output: output == "density" ? nil : output,
                                       dataset: dataset, options: options)
            if output == nil {
                whole.result.blocks.append(.table(table(statistics, by: by, options: options, dataset: dataset)))
            }
            return whole
        }
        guard by == "locus" || !options.populations.isEmpty else {
            throw RequestProblem(parameter: "by", "This dataset has no populations, so use by: none or locus.")
        }
        guard !["latitude", "longitude"].contains(by) || options.hasCoordinates else {
            throw RequestProblem(parameter: "by", "This dataset has no coordinates.")
        }
        if !(["population", "locus", "population_and_locus"] + axes).contains(by) {
            return try byGroup(statistics, in: by, output: output, dataset: dataset, options: options)
        }
        if by == "population", output == "plot" {
            return try violins(statistics, in: "population", groups: options.populations, dataset: dataset)
        }
        if output == "density" {
            let values = calculators(statistics, dataset, options).map { calculator in
                options.populations.map { calculator.groupValue($0, locus: nil) }
            }
            return amongGroups(statistics, values, names: options.populations.map(\.name), grouping: "population",
                               caption: averaged(options))
        }
        if output == "plot" || output == "bars" {
            return try plots(statistics, by: by, dataset: dataset, options: options)
        }
        let table = table(statistics, by: by, options: options, dataset: dataset)
        return CapabilityOutput(ResultDocument("Genetic diversity", [.table(table)],
                                               notes: by == "sample_size" ? incomplete(dataset, options) : []))
    }

    /// A note that a population's N isn't the same at every locus, if it isn't.
    private static func incomplete(_ dataset: ImportedDataset, _ options: DiversityPlotOptions) -> [ResultNote] {
        let calculator = DiversityPlotCalculator(dataset: dataset, options: options, response: .He)
        let varies = options.populations.contains { population in
            let genotyped = calculator.genotypedCount(in: population)
            return options.loci.contains { calculator.genotypedCount(in: population, locus: $0) < genotyped }
        }
        return varies ? [.method("Some genotypes are missing, so fewer than N adults were used at some loci.")] : []
    }

    /// The statistics' names, for a caption.
    ///
    /// - Parameter statistics: The statistics.
    /// - Returns: Each symbol with its name, separated by semicolons.
    static func names(_ statistics: [DiversityType]) -> String {
        statistics.map { "\($0.rawValue), \($0.name.lowercased())" }.joined(separator: "; ")
    }

    // MARK: - Without a partition

    /// Each statistic's density over the loci and a summary of its values, or its values along the contigs.
    private static func acrossLoci(_ statistics: [DiversityType], by: String, output: String?, dataset: ImportedDataset,
                                   options: DiversityPlotOptions) throws -> CapabilityOutput {
        let values = LocusValues(loci: dataset.matrix.loci, statistics: statistics.map { statistic in
            let calculator = DiversityPlotCalculator(dataset: dataset, options: options, response: statistic)
            return LocusValues.Statistic(symbol: statistic.rawValue, name: statistic.name,
                                         values: calculator.locusValues(sample: .pooled).map(\.value))
        })
        let caption = "\(names(statistics)). Computed at each locus from all adults together"
        if by == "contig" {
            if ["plot", "bars", "density"].contains(output) {
                let (blocks, notes) = try values.spreadByContig(isMean: output == "bars")
                return CapabilityOutput(ResultDocument("Genetic diversity by contig", blocks, notes: notes))
            }
            let (table, notes) = try values.contigTable(caption: caption
                                                        + ", then averaged over the loci on each contig.")
            return CapabilityOutput(ResultDocument("Genetic diversity by contig", [.table(table)], notes: notes))
        }
        if by == "position" {
            if output == "table" {
                let (table, notes) = try values.positionTable(caption: caption + ".")
                return CapabilityOutput(ResultDocument("Genetic diversity by position", [.table(table)], notes: notes))
            }
            let (blocks, notes) = try values.alongContigs()
            return CapabilityOutput(ResultDocument("Genetic diversity by position", blocks, notes: notes))
        }
        var (blocks, notes) = output == "table" ? ([], []) : values.densities()
        if output != "plot" || blocks.isEmpty {
            blocks.append(.table(values.summary(caption: caption + ", then summarized across loci.")))
        }
        if let missing = values.missing { notes.append(missing) }
        return CapabilityOutput(ResultDocument("Genetic diversity", blocks, notes: notes))
    }

    // MARK: - By a partition

    /// The adults in each group of a partition, and a note on those in none.
    ///
    /// - Parameters:
    ///   - grouping: The partition's name.
    ///   - dataset: The genotypes.
    /// - Returns: The groups with their adults, and the note, if there is one.
    static func groups(in grouping: String, dataset: ImportedDataset)
        -> (groups: [DiversityPlotOptions.Group], notes: [ResultNote]) {
        let members = Dictionary(grouping: dataset.adultOrdinals) {
            dataset.group(ofIndividualAt: $0, in: grouping) ?? ""
        }
        let unknown = members[""]?.count ?? 0
        return (dataset.populationGroups(in: grouping).map {
            DiversityPlotOptions.Group(name: $0, ordinals: members[$0] ?? [])
        }, unknown == 0 ? [] : [.method("\(unknown.reportText) adults were left out because they have no "
                                               + "\(grouping).")])
    }

    /// Diversity within the groups of a larger stratum, or of text the populations were decorated with.
    private static func byGroup(_ statistics: [DiversityType], in grouping: String, output: String?,
                                dataset: ImportedDataset, options: DiversityPlotOptions) throws -> CapabilityOutput {
        let (groups, notes) = groups(in: grouping, dataset: dataset)
        if output == "plot" {
            var output = try violins(statistics, in: grouping, groups: groups, dataset: dataset)
            output.result.notes += notes
            return output
        }
        let values = calculators(statistics, dataset, options).map { calculator in
            groups.map { calculator.groupValue($0, locus: nil) }
        }
        let columns = zip(statistics, values).map { FigureColumn(name: $0.rawValue, role: .y, values: .numbers($1)) }
        let caption = "Computed at each locus from a group’s adults together, whichever population they are in, then "
            + "averaged over the \(options.loci.count.reportText) loci."
        if output == "density" {
            var output = amongGroups(statistics, values, names: groups.map(\.name), grouping: grouping,
                                     caption: caption)
            output.result.notes += notes
            return output
        }
        func names(role: DataColumnRole?) -> FigureColumn {
            FigureColumn(name: grouping, role: role, values: .text(groups.map(\.name)))
        }
        if output == "bars" {
            return CapabilityOutput(ResultDocument("Genetic diversity",
                                                   zip(statistics, columns).map { statistic, column in
                .plot(ResultPlot(ResultTable([names(role: .x), column],
                                             caption: "\(self.names([statistic])). \(caption)"),
                                 form: .bars, xLabel: grouping, yLabel: statistic.name))
            }, notes: notes))
        }
        let adults = FigureColumn(name: "adults", values: .numbers(groups.map { Double($0.ordinals.count) }))
        return CapabilityOutput(ResultDocument("Genetic diversity", [
            .table(ResultTable([names(role: nil), adults] + columns, caption: "\(self.names(statistics)). \(caption)")),
        ], notes: notes))
    }

    /// The calculators that estimate some statistics.
    ///
    /// - Parameters:
    ///   - statistics: The statistics.
    ///   - dataset: The genotypes.
    ///   - options: The dataset's populations and loci.
    /// - Returns: A calculator for each statistic, in the same order.
    static func calculators(_ statistics: [DiversityType], _ dataset: ImportedDataset,
                                    _ options: DiversityPlotOptions) -> [DiversityPlotCalculator] {
        statistics.map { DiversityPlotCalculator(dataset: dataset, options: options, response: $0) }
    }

    /// Says how a population's value was made, for a caption.
    ///
    /// - Parameter options: The dataset's populations and loci.
    /// - Returns: A sentence.
    static func averaged(_ options: DiversityPlotOptions) -> String {
        "Computed at each locus within a population, then averaged over the \(options.loci.count.reportText) loci."
    }

    /// How one value for each group is spread among the groups, as a density and a summary.
    private static func amongGroups(_ statistics: [DiversityType], _ values: [[Double?]], names: [String],
                                    grouping: String, caption: String) -> CapabilityOutput {
        let isPopulation = grouping == "population"
        let spread = ValueSpread(names: names, unit: isPopulation ? grouping : "\(grouping) group",
                                 units: isPopulation ? "populations" : "\(grouping) groups",
                                 statistics: zip(statistics, values).map {
            LocusValues.Statistic(symbol: $0.rawValue, name: $0.name, values: $1)
        })
        var (blocks, notes) = spread.densities()
        blocks.append(.table(spread.summary(caption: "\(self.names(statistics)). \(caption)")))
        let empty = names.indices.count { index in values.contains { $0[index]?.isFinite != true } }
        if empty > 0 {
            let lacking = empty == 1 ? spread.unit + " lacks" : spread.units + " lack"
            notes.append(.result("\(empty.reportText) \(lacking) a value, because none of the loci vary there or too "
                                 + "few genotypes are present."))
        }
        return CapabilityOutput(ResultDocument("Genetic diversity across \(spread.units)", blocks, notes: notes))
    }

    /// The spread over loci of each statistic within each group.
    private static func violins(_ statistics: [DiversityType], in grouping: String,
                                groups: [DiversityPlotOptions.Group], dataset: ImportedDataset) throws
                                    -> CapabilityOutput {
        let loci = dataset.matrix.loci
        // One set of frequencies serves every statistic.
        let frequencies = groups.map { group in
            loci.indices.map { dataset.matrix.frequencies(atLocus: $0, over: group.ordinals) }
        }
        var blocks: [ResultDocument.Block] = [], notes: [ResultNote] = []
        for statistic in statistics {
            let plot = try LocusSpread(symbol: statistic.rawValue, name: statistic.name, grouping: grouping,
                                       groups: zip(groups, frequencies).map { group, frequencies in
                LocusSpread.Group(name: group.name, values: zip(loci, frequencies).compactMap { locus, frequencies in
                    guard let value = statistic.value(of: frequencies), value.isFinite else { return nil }
                    return (locus.name, value)
                })
            }, caption: "\(names([statistic])), at each of \(loci.count.reportText) "
                + "\(loci.count == 1 ? "locus" : "loci") "
                + "from all the adults in each \(grouping).", isPaired: true).plot()
            blocks.append(plot.block)
            notes += plot.notes
        }
        return CapabilityOutput(ResultDocument("Genetic diversity", blocks, notes: notes))
    }

    /// The table of the statistics by locus, by population, or by both.
    private static func table(_ statistics: [DiversityType], by: String, options: DiversityPlotOptions,
                              dataset: ImportedDataset) -> ResultTable {
        let calculators = Self.calculators(statistics, dataset, options), populations = options.populations
        var columns: [FigureColumn] = []
        let caption: String
        switch by {
        case "locus":
            columns.append(FigureColumn(name: "locus", values: .text(options.loci)))
            columns += calculators.map { calculator in
                let values = calculator.locusValues(sample: .pooled)
                return FigureColumn(name: calculator.response.rawValue, values: .numbers(values.map(\.value)))
            }
            caption = "Computed from all adults together."
        case "population_and_locus":
            let rows = populations.flatMap { population in options.loci.map { (population, $0) } }
            columns += [FigureColumn(name: "population", values: .text(rows.map(\.0.name))),
                        FigureColumn(name: "locus", values: .text(rows.map(\.1)))]
            columns += calculators.map { calculator in
                FigureColumn(name: calculator.response.rawValue, values: .numbers(rows.map {
                    calculator.groupValue($0, locus: $1)
                }))
            }
            caption = "Computed separately at each locus within each population."
        default:
            columns.append(FigureColumn(name: "population", values: .text(populations.map(\.name))))
            if let axis = predictor(by), axis.isContinuous, let calculator = calculators.first {
                columns.append(FigureColumn(name: axis == .sampleSize ? "N" : by, values: .numbers(populations.map {
                    calculator.predictorValue(axis, for: $0)
                })))
            }
            columns += calculators.map { calculator in
                FigureColumn(name: calculator.response.rawValue, values: .numbers(populations.map {
                    calculator.groupValue($0, locus: nil)
                }))
            }
            caption = averaged(options)
                + (by == "sample_size" ? " N is the number of adults genotyped at one or more of them." : "")
        }
        return ResultTable(columns, caption: "\(names(statistics)). \(caption)")
    }

    /// The x-axis an option names, or `nil` if it can't be one.
    private static func predictor(_ by: String) -> DiversityPlotSpec.Predictor? {
        by == "sample_size" ? .sampleSize : DiversityPlotSpec.Predictor(rawValue: by)
    }

    /// The statistics plotted against what `by` names, one plot for each.
    private static func plots(_ statistics: [DiversityType], by: String, dataset: ImportedDataset,
                              options: DiversityPlotOptions) throws -> CapabilityOutput {
        guard let predictor = predictor(by) else {
            throw RequestProblem(parameter: "output", "Each locus within each population can only be a table.")
        }
        var blocks: [ResultDocument.Block] = [], notes: [ResultNote] = []
        for statistic in statistics {
            let spec = DiversityPlotSpec(response: statistic, predictor: predictor,
                                         sample: by == "locus" || options.populations.isEmpty
                                             ? .pooled : .meanWithinGroups)
            let data = DiversityPlotData(spec: spec, dataset: dataset)
            guard let table = data.dataTable(spec: spec), let form = data.plotForm(spec: spec) else {
                if case .unavailable(let reason) = data.content { throw RequestProblem(reason) }
                throw RequestProblem("There is nothing to plot.")
            }
            blocks.append(.plot(ResultPlot(ResultTable(table, caption: spec.suggestedLegend(options: options)),
                                           form: form,
                                           xLabel: predictor == .sampleSize ? "N, adults genotyped" : data.xLabel,
                                           yLabel: data.yLabel)))
            notes += data.exportNotes.map { .result($0) }
        }
        if predictor == .sampleSize { notes += incomplete(dataset, options) }
        return CapabilityOutput(ResultDocument("Genetic diversity", blocks, notes: notes))
    }
}
