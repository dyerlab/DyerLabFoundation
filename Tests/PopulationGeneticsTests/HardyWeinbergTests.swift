//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergTests.swift
//  PopulationGeneticsTests
//
//  HardyWeinbergAnalysis against gstudio's hwe.test() (1.15.4) on arapat,
//  overall and per Population, and Matrix's chi-square and binomial tails
//  against R's pchisq() and binom.test() (Fixtures/generate_hwe_fixtures.R).
//
//  Created by Rodney Dyer on 2026.11.16.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Matrix
@testable import PopulationGenetics

struct HardyWeinbergTests {

    struct Row: Decodable {
        let stratum: String?
        let locus: String
        let statistic: Double
        let df: Int
        let p: Double
        let corrected: Bool
        let exact: Double
        let permuted: Bool
        let B: Int
        let seed: UInt64
        let genotypes: [String]?
    }

    struct ChiSquare: Decodable { let x: Double; let df: Double; let p: Double }
    struct Binomial: Decodable { let k: Int; let n: Int; let prob: Double; let p: Double }

    struct Fixtures: Decodable {
        let overall: [Row]
        let strata: [Row]
        let rare: Row
        let chisq: [ChiSquare]
        let binom: [Binomial]
    }

    private func url(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
    }

    private func load() throws -> (Fixtures, ImportedDataset) {
        let fixtures = try JSONDecoder().decode(Fixtures.self, from: Data(contentsOf: url("hwe_fixtures.json")))
        let csv = try String(contentsOf: url("arapat_genotypes.csv"), encoding: .utf8)
        return (fixtures, try importPopulationTable(csv: csv, layout: PopulationImportLayout(
            strataColumns: ["Population"], nameColumn: "ID")))
    }

    private func check(_ outcome: HardyWeinbergOutcome?, _ r: Row) {
        let context = "\(r.stratum ?? "all") \(r.locus)"
        guard let outcome else {
            Issue.record("no test for \(context)")
            return
        }
        #expect(abs(outcome.statistic - r.statistic) <= 1e-10 * max(1, r.statistic), "\(context)")
        #expect(outcome.degreesOfFreedom == r.df, "\(context)")
        #expect(outcome.permutations == nil, "\(context)")
        #expect(abs((outcome.pValue ?? .nan) - r.p) <= 1e-10 * max(r.p, 1e-300) + 1e-14, "\(context)")
        #expect(outcome.isCorrected == r.corrected, "\(context)")
    }

    /// The exact P: closed form for two alleles, and R's own permutations for more.
    private func checkExact(_ test: HardyWeinbergAnalysis?, _ r: Row) throws {
        let context = "\(r.stratum ?? "all") \(r.locus)"
        let test = try #require(test, "no test for \(context)")
        let outcome = try #require(test.run(options: AnalysisOptions(iterations: r.B, seed: r.seed)))
        let p = try #require(outcome.pValue)
        #expect(abs(p - r.exact) <= 1e-10, "\(context): \(p) vs \(r.exact)")
        #expect((outcome.permutations != nil) == r.permuted, "\(context)")
        #expect(outcome.statistic.isNaN && outcome.degreesOfFreedom == nil, "\(context)")
    }

    @Test func exactTestsMatchGstudioDrawForDraw() throws {
        let (fixtures, dataset) = try load()
        let overall = HardyWeinbergAnalysis.tests(dataset: dataset)
        #expect(overall.count == fixtures.overall.count)
        for r in fixtures.overall { try checkExact(overall.first { $0.locus == r.locus }, r) }
        let strata = HardyWeinbergAnalysis.tests(dataset: dataset, level: "Population")
        #expect(strata.count == fixtures.strata.count)
        for r in fixtures.strata {
            try checkExact(strata.first { $0.stratum == r.stratum && $0.locus == r.locus }, r)
        }
    }

    /// One copy of a rare allele at a locus in equilibrium must not look like a departure from it.
    @Test func aRareAlleleDoesNotInflateTheChiSquare() throws {
        let rare = try load().0.rare
        let genotypes = try #require(rare.genotypes)
        let csv = "Population,ID,rare\n" + genotypes.enumerated().map { "P,I\($0),\($1)" }.joined(separator: "\n")
        let matrix = try importPopulationTable(csv: csv, layout: PopulationImportLayout(
            strataColumns: ["Population"], nameColumn: "ID")).matrix
        check(HardyWeinbergAnalysis(matrix: matrix, locus: 0, method: .chiSquare)?.run(), rare)
        try checkExact(HardyWeinbergAnalysis(matrix: matrix, locus: 0), rare)
        #expect(rare.p > 0.9 && rare.exact > 0.9)
    }

    @Test func aPermutationTestNeedsPermutations() throws {
        let (_, dataset) = try load()
        let test = try #require(HardyWeinbergAnalysis.tests(dataset: dataset).first { $0.usesPermutations })
        #expect(test.run(options: AnalysisOptions(iterations: 0))?.pValue == nil)
    }

    @Test func chiSquareTestsMatchGstudioOverallAndByStratum() throws {
        let (fixtures, dataset) = try load()
        let overall = HardyWeinbergAnalysis.tests(dataset: dataset, method: .chiSquare)
        #expect(overall.count == fixtures.overall.count)
        for r in fixtures.overall { check(overall.first { $0.locus == r.locus }?.run(), r) }

        let strata = HardyWeinbergAnalysis.tests(dataset: dataset, level: "Population", method: .chiSquare)
        #expect(strata.count == fixtures.strata.count)
        for r in fixtures.strata {
            check(strata.first { $0.stratum == r.stratum && $0.locus == r.locus }?.run(), r)
        }
    }

    @Test func expectedCountsFollowHardyWeinbergProportions() throws {
        let (_, dataset) = try load()
        let test = try #require(HardyWeinbergAnalysis(matrix: dataset.matrix, locus: 1, method: .chiSquare))
        #expect(abs(test.counts.reduce(0) { $0 + $1.expected } - Double(test.sampleSize)) < 1e-9)
        #expect(test.counts.count == test.alleleCount * (test.alleleCount + 1) / 2)
        let run = try #require(test.perform())
        #expect(run.report.results.contains("χ²"))
        #expect(run.report.methods.contains("\(test.sampleSize) individuals"))
        let exact = try #require(HardyWeinbergAnalysis(matrix: dataset.matrix, locus: 1)?
            .perform(options: AnalysisOptions(iterations: 99)))
        #expect(exact.report.methods.contains("exact test"))
        #expect(!exact.report.results.contains("χ²") && !exact.report.results.contains("{"))
    }

    @Test func smallSamplesAndRareGenotypesAreNoted() throws {
        let (_, dataset) = try load()
        let small = try #require(HardyWeinbergAnalysis.tests(dataset: dataset, level: "Population",
                                                                    method: .chiSquare).first)
        #expect(small.notes.contains { $0.message.contains("Under 50 individuals") })
        #expect(small.notes.contains { $0.message.contains("use the exact test") })
        let exact = try #require(HardyWeinbergAnalysis.tests(dataset: dataset, level: "Population").first)
        #expect(!exact.notes.contains { $0.message.contains("chi-square") })
    }

    @Test func chiSquareAndBinomialTailsMatchR() throws {
        let (fixtures, _) = try load()
        for c in fixtures.chisq {
            let p = chiSquareUpperTail(c.x, degreesOfFreedom: c.df)
            #expect(abs(p - c.p) <= 1e-12 * max(c.p, 1e-300) + 1e-15, "χ² \(c.x) df \(c.df): \(p) vs \(c.p)")
        }
        for b in fixtures.binom {
            let p = binomialUpperTail(successes: b.k, trials: b.n, probability: b.prob)
            #expect(abs(p - b.p) <= 1e-10 * max(b.p, 1e-300) + 1e-15, "binom \(b.k)/\(b.n) p \(b.prob)")
        }
    }
}
