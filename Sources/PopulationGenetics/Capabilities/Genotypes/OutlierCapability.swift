//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Looks for loci whose differentiation stands out, by ``OutlierAnalysis``.
public enum OutlierCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "outlier_loci", title: "Outlier loci",
        summary: "Which loci stand out from the rest in how different the populations are? Suggests loci to look at "
            + "more closely, as candidates for selection, by two methods: a chi-square fitted to Fst (as OutFLANK) and "
            + "simulated neutral loci (as FDIST). Neither is a test of selection.",
        isNotFor: "The value of Fst at each locus: use genetic_structure by locus.",
        synonyms: ["outliers", "Fst outliers", "loci under selection", "selection scan", "FDIST", "OutFLANK"],
        example: "Find the outlier loci", accepts: .genotypes,
        requirements: [DataRequirement(OutlierMethod.islandModel.fewestLoci, .loci), DataRequirement(3, .populations)],
        parameters: [
            ParameterDescription("methods", "How they are found. Leave it out for both, unless the request names one.",
                                 .choice([
                ParameterChoice("chi_square", "A chi-square fitted to the middle of the loci’s Fst (after Whitlock & "
                                + "Lotterhos 2015); for at least \(OutlierMethod.chiSquare.fewestLoci) loci, and "
                                + "high Fst only", synonyms: ["OutFLANK", "chi-square", "chi square"]),
                ParameterChoice("island_model", "Neutral loci simulated under the island model (after Beaumont & "
                                + "Nichols 1996); high and low Fst",
                        synonyms: ["FDIST", "FDIST2", "LOSITAN", "simulation"]),
            ]), allowsSeveral: true, whenOmitted: .uses(.list(OutlierMethod.allCases.map(\.rawValue)))),
            ParameterDescription("threshold",
                                 "The false discovery rate: the share of the loci found that may be there by "
                                 + "chance.", .number(0.0001...0.5), whenOmitted: .uses(.number(0.05))),
            ParameterDescription("simulations", "Loci simulated under the island model.", .integer(10_000...2_000_000),
                                 whenOmitted: .uses(.integer(OutlierAnalysis.defaultSimulations))),
            ParameterDescription("output", "How it is shown. A table of the loci found always follows a plot.",
                                 .choice([
                ParameterChoice("plot", "Fst against expected heterozygosity", synonyms: ["scatter"]),
                ParameterChoice("position", "Fst by position on the contig",
                                synonyms: ["along the contig", "along the chromosome", "genome scan", "manhattan"]),
                ParameterChoice("table", "Every locus tested, in a table"),
            ]), whenOmitted: .uses(.text("plot"))),
            ParameterDescription("minimum_adults",
                                 "The fewest adults genotyped in a population for it to count at a locus.",
                                 .integer(1...1000), whenOmitted: .uses(.integer(OutlierAnalysis.defaultFewestAdults))),
            ParameterDescription("populations_genotyped",
                                 "The share of the populations that must count at a locus for it to "
                                 + "be tested: 0.75 for 75%.", .number(0...1),
                                 whenOmitted: .uses(.number(OutlierAnalysis.defaultShareOfPopulations))),
            ParameterDescription("minimum_he", "The least expected heterozygosity of a locus that is tested.",
                                 .number(0...0.5),
                                 whenOmitted: .uses(.number(OutlierAnalysis.defaultLeastHeterozygosity))),
            .level, .seed,
        ])

    /// Finds the loci.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The methods, false discovery rate, simulations, form, level and seed.
    ///   - context: The dataset's name, which isn't used.
    /// - Returns: The plot, the loci found and the report.
    /// - Throws: A `RequestProblem` if there are too few loci or populations to use.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let methods = (arguments.list("methods") ?? []).compactMap(OutlierMethod.init(rawValue:))
        let fewest = methods.map(\.fewestLoci).min() ?? OutlierMethod.islandModel.fewestLoci
        let adults = arguments.values["minimum_adults"] == nil ? OutlierAnalysis.defaultFewestAdults
            : arguments.integer("minimum_adults")
        guard let analysis = OutlierAnalysis(dataset: input, level: arguments.text("level"),
                                             methods: methods.isEmpty ? OutlierMethod.allCases : methods,
                                             threshold: arguments.number("threshold") ?? 0.05,
                                             fewestAdults: adults,
                                             shareOfPopulations: arguments.number("populations_genotyped")
                                                 ?? OutlierAnalysis.defaultShareOfPopulations,
                                             leastHeterozygosity: arguments.number("minimum_he")
                                                 ?? OutlierAnalysis.defaultLeastHeterozygosity) else {
            throw RequestProblem("Outliers can’t be looked for in these genotypes. It takes at least \(fewest) "
                + "loci with two alleles, neither of them rare, and three populations with at least \(adults) adults "
                + "genotyped. The limits can be changed: minimum_adults, populations_genotyped and minimum_he.")
        }
        let options = AnalysisOptions(iterations: arguments.integer("simulations"), seed: arguments.seed)
        guard let outcome = analysis.run(options: options) else {
            throw RequestProblem("Neither method can be used, because the populations don’t differ more than sampling "
                                 + "alone would make them.")
        }
        let output = arguments.text("output") ?? "plot"
        var blocks: [ResultDocument.Block] = [], notes: [ResultNote] = []
        switch output {
        case "table":
            blocks.append(.table(table(outcome.loci, outcome, caption: "Every locus tested. " + legend(outcome))))
        case "position":
            let plots = try LocusValues(loci: outcome.loci.map { input.matrix.loci[$0.index] }, statistics: [
                LocusValues.Statistic(symbol: "Fst", name: "Fst", values: outcome.loci.map(\.fst)),
            ], kinds: kinds(outcome)).alongContigs()
            blocks += plots.blocks
            notes += plots.notes
        default:
            blocks.append(scatter(outcome))
        }
        if output != "table" {
            let found = outcome.candidates
            blocks.append(found.isEmpty
                ? .text("No locus stands out at a false discovery rate of "
                        + "\(ParameterValue.number(analysis.threshold).description).")
                : .table(table(found.sorted { smallest($0) < smallest($1) }, outcome,
                               caption: "The loci that stand out, as suggestions to look at more closely. "
                                   + legend(outcome))))
        }
        return CapabilityOutput(ResultDocument("Outlier loci", blocks,
                                               report: analysis.report(for: outcome, options: options), notes: notes))
    }

    // MARK: - Showing

    /// A locus's smallest P, over the methods.
    private static func smallest(_ locus: OutlierLocus) -> Double { locus.findings.values.map(\.pValue).min() ?? 1 }

    /// Who suggests a locus, or "Not an outlier".
    private static func kind(_ locus: OutlierLocus) -> String {
        let methods = locus.calledBy
        return methods.isEmpty ? "Not an outlier"
            : methods.count > 1 ? "Both methods" : "\(methods[0].displayName) only"
    }

    /// What each locus is drawn as: who suggests it, or only “Outlier” with one method.
    private static func kinds(_ outcome: OutlierOutcome) -> [String] {
        outcome.loci.map { outcome.methods.count > 1 || $0.calledBy.isEmpty ? kind($0) : "Outlier" }
    }

    /// Fst against heterozygosity, with the loci that aren't outliers first so that they are drawn under the rest.
    private static func scatter(_ outcome: OutlierOutcome) -> ResultDocument.Block {
        let kinds = kinds(outcome), loci = outcome.loci
        let order = loci.indices.filter { loci[$0].calledBy.isEmpty }
            + loci.indices.filter { !loci[$0].calledBy.isEmpty }
        var columns = [
            FigureColumn(name: "locus", role: .label, values: .text(order.map { loci[$0].name })),
            FigureColumn(name: "He", role: .x, values: .numbers(order.map { loci[$0].heterozygosity })),
            FigureColumn(name: "Fst", role: .y, values: .numbers(order.map { loci[$0].fst })),
            FigureColumn(name: "kind", role: .series, values: .text(order.map { kinds[$0] })),
        ]
        var caption = "Fst, not corrected for sample size, against expected heterozygosity at "
                      + "\(loci.count.reportText) loci."
        if !outcome.limits.isEmpty {
            columns.append(FigureColumn(name: "lower", role: .lower,
                                        values: .numbers(order.map { outcome.limits[$0].lowerBound })))
            columns.append(FigureColumn(name: "upper", role: .upper,
                                        values: .numbers(order.map { outcome.limits[$0].upperBound })))
            caption += " The dashed lines hold 99% of neutral loci under the island model."
        }
        return .plot(ResultPlot(ResultTable(columns, caption: caption), form: .scatter,
                                xLabel: "Expected heterozygosity", yLabel: "Fst"))
    }

    /// Explains the table's columns.
    private static func legend(_ outcome: OutlierOutcome) -> String {
        "Fst isn’t corrected for sample size, so it is higher than θ. P is the chance of a value this extreme at a "
            + "neutral locus, and q the false discovery rate at which the locus would be called."
    }

    /// A table of some loci, with each method's P and q.
    private static func table(_ loci: [OutlierLocus], _ outcome: OutlierOutcome, caption: String) -> ResultTable {
        var columns = [
            FigureColumn(name: "locus", values: .text(loci.map(\.name))),
            FigureColumn(name: "He", values: .numbers(loci.map(\.heterozygosity))),
            FigureColumn(name: "Fst", values: .numbers(loci.map(\.fst))),
        ]
        for method in outcome.methods {
            let name = method.displayName.lowercased(), findings = loci.map { $0.findings[method] }
            columns.append(FigureColumn(name: "\(name) P", values: .numbers(findings.map { $0?.pValue })))
            columns.append(FigureColumn(name: "\(name) q", values: .numbers(findings.map { $0?.qValue })))
        }
        columns.append(FigureColumn(name: "suggested by", values: .text(loci.map { locus in
            let isLow = locus.calledBy.contains { locus.findings[$0]?.direction == .low }
            return locus.calledBy.isEmpty ? "–" : kind(locus).lowercased() + (isLow ? ", for low Fst" : "")
        })))
        return ResultTable(columns, caption: caption)
    }
}
