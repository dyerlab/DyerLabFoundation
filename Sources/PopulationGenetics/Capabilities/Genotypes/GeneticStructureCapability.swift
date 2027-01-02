//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticStructureCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

/// Estimates how different populations are, by any of the usual statistics: one door to all of them, as gstudio's
/// `genetic_structure()` is.
///
/// Φ_ST and θ give one value over all loci, with the variance components behind it and a permutation test. The other
/// statistics have no variance components, so they come as a value for each locus and for all loci together. Any of
/// them can be asked for either way.
public enum GeneticStructureCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "genetic_structure", title: "Genetic structure",
        summary: "How different are populations from each other? Differentiation by Φ_ST from an AMOVA (the "
            + "default), Weir & Cockerham’s θ (Fst), G′st, Dest, Gst, F_IS or F_IT: one value over all loci with an "
            + "AMOVA table "
            + "and permutation test, or a value for each locus as a table or plot.",
        isNotFor: "A value for each pair of populations: use genetic_distance. Variation or inbreeding within each "
            + "population: use genetic_diversity.",
        synonyms: ["AMOVA", "differentiation", "divergence", "F-statistics", "variance components"],
        example: "Are the populations different?", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(2, .populations)],
        parameters: [
            ParameterDescription("statistics", "What to estimate. Leave it out unless the request names one.", .choice([
                ParameterChoice("phi_st_genotypes", "Φ_ST from a one-level AMOVA of individuals, with Smouse & "
                                + "Peakall’s (1999) distances between genotypes",
                                synonyms: ["phi_st", "PhiST", "Phi", "ΦST", "Φ_ST", "one-level AMOVA",
                                           "Smouse & Peakall"]),
                ParameterChoice("theta", "Weir & Cockerham’s θ (1984), the usual Fst: an AMOVA with a level for "
                                + "individuals within populations, which also gives F_IS and F_IT",
                                synonyms: ["Fst", "Weir and Cockerham", "AMOVA with individuals within populations"]),
                ParameterChoice("phi_st_gene_copies", "Φ_ST from a one-level AMOVA of gene copies, two for each "
                                + "individual", synonyms: ["haplotypic PhiST"]),
                ParameterChoice("gst_prime", "G′st (Hedrick 2005), for loci with many alleles",
                                synonyms: ["G'st", "G′st", "Hedrick's G'st"]),
                ParameterChoice("dest", "Dest (Jost 2008), for loci with many alleles",
                                synonyms: ["Jost's D", "D", "Djost"]),
                ParameterChoice("gst", "Gst (Nei 1973), only if asked for by name: it is too low at loci with many "
                                + "alleles", synonyms: ["Nei's Gst"]),
                ParameterChoice("f_is", "F_IS (Weir & Cockerham 1984), over all populations together",
                                synonyms: ["Fis"]),
                ParameterChoice("f_it", "F_IT (Weir & Cockerham 1984)", synonyms: ["Fit"]),
            ]), allowsSeveral: true, whenOmitted: .uses(.list(["phi_st_genotypes"]))),
            ParameterDescription("by", "Whether to give one value or one for each locus.", .choice([
                ParameterChoice("overall", "One value over all loci", synonyms: ["all loci", "multilocus", "none"]),
                ParameterChoice("locus", "Each locus, and all loci together",
                                synonyms: ["loci", "marker", "markers", "each locus"]),
            ]), whenOmitted: .means("overall for one of phi_st_genotypes, theta or phi_st_gene_copies as a table, "
                                    + "otherwise by locus")),
            ParameterDescription("output", "How it is shown. All but table show the values at each locus.", .choice([
                ParameterChoice("table", "Table"),
                ParameterChoice("density", "The density of the values across loci, with a summary",
                                synonyms: ["plot", "distribution", "histogram"]),
                ParameterChoice("position", "Values by position on the contig",
                                synonyms: ["along the contig", "along the chromosome", "locus position", "map position",
                                           "genome scan"]),
                ParameterChoice("contig", "A violin of the values at the loci on each contig",
                                synonyms: ["by contig", "contigs", "chromosomes", "scaffolds"]),
            ]), whenOmitted: .means("a table, with the density first by locus for more than "
                                    + "\(LocusValues.tableLimit) loci")),
            .level,
            ParameterDescription("permutations", "Permutations in the significance test. 0 estimates without testing.",
                                 .integer(0...99_999),
                                 whenOmitted: .means("\(StructureSpec.defaultPermutations) overall, 0 by locus")),
            .seed,
            ParameterDescription("heterozygosity", "How Hs and Ht are estimated for Gst, G′st and Dest.", .choice([
                ParameterChoice("nei_chesser", "Corrected for sample size and observed heterozygotes, as hierfstat",
                                synonyms: ["Nei & Chesser", "hierfstat"]),
                ParameterChoice("jost", "Corrected for sample size alone, as mmod and gstudio",
                                synonyms: ["mmod", "gstudio"]),
                ParameterChoice("uncorrected", "Not corrected (Nei 1973)"),
            ]), whenOmitted: .usesIfNeeded("nei_chesser, for Gst, G′st and Dest")),
        ])

    /// Estimates the statistics.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The statistics, whether by locus, the form, level, permutations, seed and estimator.
    ///   - context: Told the progress.
    /// - Returns: The table or plot, and the report.
    /// - Throws: A `RequestProblem` if nothing can be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let names = arguments.list("statistics") ?? ["phi_st_genotypes"], output = arguments.text("output")
        let isPlot = output.map { $0 != "table" } ?? false
        let partitioned = names.count == 1 ? partitioned(names[0]) : nil
        guard arguments.text("by") != "overall" || !isPlot else {
            throw RequestProblem(parameter: "output", "One value over all loci can’t be plotted. Use by: locus.")
        }
        let isOverall = arguments.text("by").map { $0 == "overall" } ?? (partitioned != nil && !isPlot)
        let columns = names.map(column)
        // F_IS and F_IT have no permutation test.
        let usual = isOverall && columns.contains(where: \.isTestable) ? StructureSpec.defaultPermutations : 0
        let permutations = arguments.values["permutations"] == nil ? usual : arguments.integer("permutations")
        let level = arguments.level(in: input)
        let isLong = input.matrix.locusCount > LocusValues.tableLimit
        var used: [String: ParameterValue] = [
            "by": .text(isOverall ? "overall" : "locus"), "permutations": .integer(permutations),
            "output": .text(isOverall || !isLong ? "table" : "density, then a table"),
        ]
        if isOverall, let partitioned {
            let spec = StructureSpec(statistic: partitioned, level: level, permutations: permutations,
                                     seed: arguments.seed)
            return try tested(spec, input, context, used: used) { result in
                var blocks = [table(result)]
                if let null = result.distribution {
                    blocks.append(.permutations(PermutationNull(observed: null.observed,
                                                                statisticLabel: spec.statisticLabel,
                                                                total: null.values.count, values: null.values)))
                }
                return CapabilityOutput(ResultDocument("Differentiation", blocks, report: result.report))
            }
        }
        let heterozygosity: StructureSpec.Heterozygosity = switch arguments.text("heterozygosity") {
        case "jost": .jost
        case "uncorrected": .uncorrected
        default: .neiChesser
        }
        let spec = StructureSpec(table: .perLocus, columns: columns, heterozygosity: heterozygosity, level: level,
                                 permutations: permutations, seed: arguments.seed)
        if columns.contains(where: [.gst, .gstPrime, .dest].contains) {
            used["heterozygosity"] = .text(arguments.text("heterozygosity") ?? "nei_chesser")
        }
        return try tested(spec, input, context, used: used) { result in
            isOverall ? overall(result) : try byLocus(result, input, output: output)
        }
    }

    /// The statistic whose variance components can be shown, or `nil` for one that has none.
    private static func partitioned(_ name: String) -> StructureSpec.Statistic? {
        switch name {
        case "phi_st_genotypes": .phiGenotypes
        case "phi_st_gene_copies": .phiGeneCopies
        case "theta": .theta
        default: nil
        }
    }

    /// The column for a statistic, by its value in the options.
    ///
    /// - Parameter name: The statistic's value, such as `gst_prime`.
    /// - Returns: Its column.
    static func column(_ name: String) -> StructureSpec.Column {
        switch name {
        case "gst": .gst
        case "gst_prime": .gstPrime
        case "dest": .dest
        case "theta": .theta
        case "phi_st_gene_copies": .phiGeneCopies
        case "f_is": .fIS
        case "f_it": .fIT
        default: .phiGenotypes
        }
    }

    /// Runs a structure analysis, showing its estimates before testing them.
    ///
    /// - Parameter made: Writes up a result, tested or not.
    /// - Returns: The output, which says so if the test was stopped early.
    private static func tested(_ spec: StructureSpec, _ input: ImportedDataset, _ context: CapabilityContext,
                               used: [String: ParameterValue], made: (StructureResult) throws -> CapabilityOutput)
        throws -> CapabilityOutput {
        let result = StructureAnalysis(spec: spec, dataset: input)?.run(estimated: { result in
            guard let observed = result.statistic, let output = try? made(result) else { return }
            context.show(output.result,
                         testing: PermutationNull(observed: observed, statisticLabel: spec.statisticLabel,
                                                             total: spec.permutations))
        }, observing: context.observer(of: spec.permutations))
        guard let result else { throw RequestProblem("Differentiation can’t be estimated from these genotypes.") }
        var output = try made(result)
        output.used = used
        let drawn = result.spec.permutations
        if drawn < spec.permutations {
            output.changed["permutations"] = .integer(drawn)
            output.result.notes.append(.warning("The test was stopped after \(drawn.reportText) of "
                                                + "\(spec.permutations.reportText) permutations, which P is based on."))
        }
        return output
    }

    /// The result's table.
    private static func table(_ result: StructureResult) -> ResultDocument.Block {
        .table(ResultTable(result.dataTable, headers: StructureResult.columnHeaders, caption: result.caption))
    }

    /// The values over all loci, of statistics with no variance components to show.
    private static func overall(_ result: StructureResult) -> CapabilityOutput {
        let spec = result.spec, all = result.locusRows.last
        var columns = [
            FigureColumn(name: "statistic", values: .text(spec.columns.map(\.header))),
            FigureColumn(name: "value", values: .numbers(all?.values ?? [])),
        ]
        if spec.isTested {
            columns.append(FigureColumn(name: "P", values: .numbers(spec.columns.map { column in
                spec.testedColumns.firstIndex(of: column).flatMap { all?.p[$0] }
            })))
        }
        return CapabilityOutput(ResultDocument("Differentiation", [
            .table(ResultTable(columns, caption: result.caption)),
        ], report: result.report))
    }

    /// Estimates differentiation at each locus: as a table when there are few, and otherwise as a density.
    private static func byLocus(_ result: StructureResult, _ input: ImportedDataset, output: String?) throws
        -> CapabilityOutput {
        let spec = result.spec, columns = spec.columns
        let title = "Differentiation by locus", count = input.matrix.locusCount
        let form = output ?? (count > LocusValues.tableLimit ? "density" : "table")
        let remarks = remarks(on: columns, input, level: spec.level)
        if form == "table" {
            return CapabilityOutput(ResultDocument(title, [table(result)], report: result.report, notes: remarks))
        }
        // The multilocus row comes last, unless there is only one locus.
        let rows = result.locusRows.prefix(input.matrix.locusCount), all = result.locusRows.dropFirst(rows.count).last
        let byName = Dictionary(rows.map { ($0.locus, $0) }) { first, _ in first }
        let values = LocusValues(loci: input.matrix.loci, statistics: columns.enumerated().map { index, column in
            let test = spec.isTested ? spec.testedColumns.firstIndex(of: column) : nil
            func probability(_ row: StructureLocusRow?) -> Double? {
                test.flatMap { test in row.flatMap { test < $0.p.count ? $0.p[test] : nil } }
            }
            return LocusValues.Statistic(
                symbol: column.header, name: column.header,
                values: input.matrix.loci.map { byName[$0.name]?.values[index] }, multilocus: all?.values[index],
                pValues: test == nil ? [] : input.matrix.loci.map { probability(byName[$0.name]) },
                multilocusP: probability(all))
        })
        var (blocks, notes) = form == "position" ? try values.alongContigs()
            : form == "contig" ? try values.spreadByContig() : values.densities()
        if form == "density", let missing = values.missing { notes.append(missing) }
        blocks.append(.table(values.summary(caption: columns.map(\.header).joined(separator: ", ")
            + " across loci. The multilocus value is of all the loci together, not the mean of their values.")))
        if output == nil { blocks.append(table(result)) }
        return CapabilityOutput(ResultDocument(title, blocks, report: result.report, notes: notes + remarks))
    }

    /// Remarks on loci where the populations are fixed for different alleles, and on values of θ that come from small
    /// samples. They only explain: what to do about the loci is the user's choice.
    private static func remarks(on columns: [StructureSpec.Column], _ input: ImportedDataset, level: String)
        -> [ResultNote] {
        let words: [StructureSpec.Column: String] = [
            .theta: "theta", .phiGenotypes: "Phi_ST", .phiGeneCopies: "Phi_ST from gene copies", .gst: "Gst",
        ]
        guard let column = columns.first(where: { words[$0] != nil }), let word = words[column],
              let data = StructureAnalysis(spec: StructureSpec(table: .perLocus, columns: [.theta], level: level),
                                           dataset: input)?.data else { return [] }
        let check = LocusExtremes(data)
        // A fixed difference is a finding. A value that comes from a tiny sample changes how the plot is read.
        return [
            check.fixedRemark(symbol: column.header, word: word).map { .result($0) },
            columns.contains(.theta) ? check.halfRemark(
                small: input.adultsByStratum(atLeast: LocusExtremes.enough, level: level).omitted
            ).map { .warning($0) } : nil,
        ].compactMap(\.self)
    }
}
