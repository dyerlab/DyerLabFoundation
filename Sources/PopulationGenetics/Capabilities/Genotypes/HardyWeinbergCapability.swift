//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Tests loci for Hardy–Weinberg equilibrium.
public enum HardyWeinbergCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "hardy_weinberg", title: "Hardy–Weinberg",
        summary: "Tests whether genotype frequencies at each locus fit Hardy–Weinberg expectations within populations.",
        synonyms: ["HWE", "HW test", "random mating"], example: "Test all loci for HWE",
        accepts: .genotypes, requirements: [DataRequirement(1, .loci)],
        parameters: [
            ParameterDescription("test", "How to test.", .choice([
                ParameterChoice("exact", "Exact test"),
                ParameterChoice("chi_square", "Chi-square test", synonyms: ["chi-squared", "chisq", "χ²"]),
            ]), whenOmitted: .uses(.text("exact"))),
            ParameterDescription("table", "Whether to summarize the tests, count rejections per locus or list "
                                          + "every test.", .choice([
                ParameterChoice("summary", "The P-values’ histogram and the number of rejections"),
                ParameterChoice("locus", "One row per locus", synonyms: ["loci", "table"]),
                ParameterChoice("tests", "Every test", synonyms: ["population", "all"]),
            ]), whenOmitted: .means("locus, with the summary first for more than "
                                      + "\(LocusValues.tableLimit) loci")),
            .loci, .level, .seed,
        ])

    /// Runs the tests.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The method, table, loci, level and seed.
    ///   - context: Told the progress.
    /// - Returns: A table.
    /// - Throws: A `RequestProblem` if no locus varies.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let method: HardyWeinbergMethod = arguments.text("test") == "chi_square" ? .chiSquare : .exact
        let level = arguments.text("level") ?? StructureOptions(dataset: input, sample: .adults).defaultLevel
        let indices = input.locusIndices(arguments.list("loci"))
        let tests = HardyWeinbergAnalysis.tests(dataset: input, level: level, loci: indices, method: method)
        let options = AnalysisOptions(iterations: HardyWeinbergAnalysis.defaultPermutations, seed: arguments.seed)
        var outcomes: [HardyWeinbergOutcome] = []
        for (done, test) in tests.enumerated() where context.shouldContinue(done, of: tests.count) {
            if let outcome = test.run(options: options) { outcomes.append(outcome) }
        }
        guard !outcomes.isEmpty else { throw RequestProblem("No locus varies enough to test.") }
        let place = level == nil ? "among all adults" : "within each group"
        let caption = "\(method.displayName) \(place)."
        let methods = methods(outcomes, method, options, place: place), results = results(outcomes)
        if arguments.text("table") == "tests" {
            return CapabilityOutput(ResultDocument("Hardy–Weinberg tests", [.table(ResultTable([
                FigureColumn(name: "group", values: .text(outcomes.map { $0.stratum ?? "all" })),
                FigureColumn(name: "locus", values: .text(outcomes.map(\.locus))),
                FigureColumn(name: "N", values: .numbers(outcomes.map { Double($0.sampleSize) })),
                FigureColumn(name: "statistic", values: .numbers(outcomes.map(\.statistic))),
                FigureColumn(name: "df", values: .numbers(outcomes.map { $0.degreesOfFreedom.map(Double.init) })),
                FigureColumn(name: "P", values: .numbers(outcomes.map(\.pValue))),
            ], caption: caption))], methods: methods, results: results))
        }
        let byLocus = Dictionary(grouping: outcomes, by: \.locus)
        let loci = indices.map { input.matrix.loci[$0].name }
        func column(_ name: String, _ value: ([Double]) -> Double?) -> FigureColumn {
            FigureColumn(name: name, values: .numbers(loci.map { value((byLocus[$0] ?? []).compactMap(\.pValue)) }))
        }
        let table = ResultDocument.Block.table(ResultTable([
            FigureColumn(name: "locus", values: .text(loci)), column("tests") { Double($0.count) },
            column("P < 0.05") { Double($0.count { $0 < 0.05 }) }, column("smallest P") { $0.min() },
        ], caption: caption))
        let blocks: [ResultDocument.Block] = switch arguments.text("table") {
        case "locus": [table]
        case "summary": summary(outcomes, byLocus: byLocus, of: loci.count, caption: caption)
        default: (loci.count > LocusValues.tableLimit
                  ? summary(outcomes, byLocus: byLocus, of: loci.count, caption: caption) : []) + [table]
        }
        return CapabilityOutput(ResultDocument("Hardy–Weinberg tests", blocks, methods: methods, results: results))
    }

    /// How the tests were done.
    private static func methods(_ outcomes: [HardyWeinbergOutcome], _ method: HardyWeinbergMethod,
                                _ options: AnalysisOptions, place: String) -> String {
        let permuted = outcomes.count { $0.permutations != nil }, count = outcomes.count
        var test = "a chi-square goodness-of-fit test over all possible genotypes"
            + (outcomes.contains(where: \.isCorrected) ? ", with a continuity correction where some were expected "
                + "fewer than five times" : "")
        if method == .exact {
            test = "an exact test conditional on the allele counts"
            let source = "P was estimated from \(options.iterations.reportText) random permutations of the alleles "
                + "among individuals (Guo & Thompson 1992; random seed \(options.seed))"
            if permuted == count {
                test += "; " + source
            } else if permuted > 0 {
                test += "; with three or more alleles, " + source
            }
        }
        return "Each locus was tested for departure from Hardy–Weinberg proportions \(place) with \(test). A locus "
            + "that doesn’t vary in a group wasn’t tested there. P wasn’t adjusted for the \(count.reportText) tests."
    }

    /// How many tests have a small P, beside how many would by chance.
    private static func results(_ outcomes: [HardyWeinbergOutcome]) -> String {
        let p = outcomes.compactMap(\.pValue)
        if p.count == 1 { return "\(outcomes[0].locus) was tested once, with \(AnalysisReport.pValue(p[0]))." }
        return "\(p.count { $0 < 0.05 }.reportText) of \(p.count.reportText) tests have P < 0.05, where about "
            + "\(AnalysisReport.number(0.05 * Double(p.count))) would by chance."
    }

    /// The tests as a whole: how the P-values are spread, and how many are small.
    private static func summary(_ outcomes: [HardyWeinbergOutcome], byLocus: [String: [HardyWeinbergOutcome]],
                                of count: Int, caption: String) -> [ResultDocument.Block] {
        let tested = outcomes.filter { $0.pValue != nil }, p = tested.compactMap(\.pValue)
        let rejected = byLocus.values.map { $0.count { ($0.pValue ?? 1) < 0.05 } }
        let table = ResultTable(statistics: [
            ("loci", Double(count)),
            ("loci that vary enough to test", Double(byLocus.count)),
            ("tests", Double(p.count)),
            ("tests with P < 0.05", Double(p.count { $0 < 0.05 })),
            ("expected by chance", 0.05 * Double(p.count)),
            ("loci with P < 0.05 in any test", Double(rejected.count { $0 > 0 })),
            ("loci with P < 0.05 in over half their tests",
             Double(zip(rejected, byLocus.values).count { 2 * $0 > $1.count })),
        ], caption: caption)
        let plot = ResultPlot(ResultTable([
            FigureColumn(name: "group", values: .text(tested.map { $0.stratum ?? "all" })),
            FigureColumn(name: "locus", values: .text(tested.map(\.locus))),
            FigureColumn(name: "P", role: .y, values: .numbers(p)),
        ], caption: "P-values of every test. If all loci were in equilibrium, they would be "
                                          + "spread about evenly, or toward 1 with few genotypes."),
                              form: .histogram(bins: 20), xLabel: "P", yLabel: "Tests")
        return [.plot(plot), .table(table)]
    }
}
