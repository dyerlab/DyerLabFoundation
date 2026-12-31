//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusDifferentiationCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Estimates differentiation at each locus.
public enum LocusDifferentiationCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "differentiation_by_locus", title: "Differentiation by locus",
        summary: "Differentiation among populations at each locus and over all loci, by any of Gst, G′st, Dest, θ, "
            + "Φ_ST, F_IS and F_IT: a table, the density across loci, or a plot along the contigs.",
        isNotFor: "One overall test with variance components: use amova.",
        synonyms: ["Gst", "G'st", "Dest", "Jost's D", "per-locus Fst", "F-statistics"],
        example: "Compute Nei’s Gst and Jost’s D for each locus", accepts: .genotypes,
        requirements: [DataRequirement(1, .loci), DataRequirement(2, .populations)],
        parameters: [
            ParameterDescription("statistics", "The statistics.", .choice([
                ParameterChoice("gst", "Gst (Nei 1973)", synonyms: ["Nei's Gst"]),
                ParameterChoice("gst_prime", "G′st (Hedrick 2005)", synonyms: ["G'st", "G′st", "Hedrick's G'st"]),
                ParameterChoice("dest", "Dest (Jost 2008)", synonyms: ["Jost's D", "D", "Djost"]),
                ParameterChoice("theta", "θ (Weir & Cockerham 1984)", synonyms: ["Fst"]),
                ParameterChoice("phi_st", "Φ_ST from gene copies", synonyms: ["PhiST"]),
                ParameterChoice("f_is", "F_IS (Weir & Cockerham 1984)", synonyms: ["Fis"]),
                ParameterChoice("f_it", "F_IT (Weir & Cockerham 1984)", synonyms: ["Fit"]),
            ]), allowsSeveral: true, whenOmitted: .uses(.list(["gst", "gst_prime", "dest"]))),
            ParameterDescription("heterozygosity", "How Hs and Ht are estimated for Gst, G′st and Dest.", .choice([
                ParameterChoice("nei_chesser", "Corrected for sample size and observed heterozygotes, as hierfstat",
                                synonyms: ["Nei & Chesser", "hierfstat"]),
                ParameterChoice("jost", "Corrected for sample size alone, as mmod and gstudio",
                                synonyms: ["mmod", "gstudio"]),
                ParameterChoice("uncorrected", "Not corrected (Nei 1973)"),
            ]), whenOmitted: .uses(.text("nei_chesser"))),
            .level, .permutations(default: 0), .seed,
            ParameterDescription("output", "How the loci are shown.", .choice([
                ParameterChoice("table", "A row for each locus, and all loci together"),
                ParameterChoice("density", "The density of the values across loci, with a summary",
                                synonyms: ["plot", "distribution", "histogram"]),
                ParameterChoice("position", "Values by position on the contig",
                                synonyms: ["along the contig", "along the chromosome", "locus position", "map position",
                                           "genome scan"]),
                ParameterChoice("contig", "A violin of the values at the loci on each contig",
                                synonyms: ["by contig", "contigs", "chromosomes", "scaffolds"]),
            ]), whenOmitted: .means("a table, with the density first for more than "
                                      + "\(LocusValues.tableLimit) loci")),
        ])

    /// Estimates the statistics.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The statistics, estimator, level, permutations and seed.
    ///   - context: Told the progress.
    /// - Returns: The table and report.
    /// - Throws: A `RequestProblem` if nothing can be estimated.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let columns = (arguments.list("statistics") ?? []).map { name -> StructureSpec.Column in
            switch name {
            case "gst": .gst
            case "gst_prime": .gstPrime
            case "dest": .dest
            case "theta": .theta
            case "phi_st": .phiGeneCopies
            case "f_is": .fIS
            default: .fIT
            }
        }
        let heterozygosity: StructureSpec.Heterozygosity = switch arguments.text("heterozygosity") {
        case "jost": .jost
        case "uncorrected": .uncorrected
        default: .neiChesser
        }
        let spec = StructureSpec(table: .perLocus, columns: columns, heterozygosity: heterozygosity,
                                 level: arguments.level(in: input), permutations: arguments.integer("permutations"),
                                 seed: arguments.seed)
        let title = "Differentiation by locus", count = input.matrix.locusCount
        let output = arguments.text("output") ?? (count > LocusValues.tableLimit ? "density" : "table")
        if output == "table" { return try AMOVACapability.structure(spec, title, input, context) }
        let result = try AMOVACapability.result(spec, input, context)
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
        var (blocks, notes) = output == "position" ? try values.alongContigs()
            : output == "contig" ? try values.spreadByContig() : values.densities()
        if output == "density", let missing = values.missing { notes.append(missing) }
        blocks.append(.table(values.summary(caption: columns.map(\.definition).joined(separator: "; ") + ". The multilocus "
            + "value divides each statistic’s numerator and denominator summed over loci, so it isn’t their mean.")))
        if arguments.text("output") == nil {
            blocks.append(.table(ResultTable(result.dataTable, headers: StructureResult.columnHeaders,
                                             caption: result.legend)))
        }
        return CapabilityOutput(ResultDocument(title, blocks, report: result.report, notes: notes))
    }
}
