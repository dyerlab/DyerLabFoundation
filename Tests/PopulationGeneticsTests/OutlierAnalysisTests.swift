//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierAnalysisTests.swift
//  PopulationGeneticsTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import PresentationZen
import Testing
@testable import PopulationGenetics

/// Loci that stand out, in simulated populations where it is known which should.
///
/// The false positive rates were measured over far more loci in a release build (2026-12-31: 0.011 and 0.010 at 0.01
/// for the two methods, with 10 islands and forward-simulated loci). These check that they stay about right.
struct OutlierAnalysisTests {

    /// SNPs in ten populations of 20 at the island model's equilibrium, Fst 0.05, some then pushed apart or together.
    static func dataset(loci: Int, high: Int = 0, low: Int = 0, seed: Int = 4) -> ImportedDataset {
        var rng = RMersenneTwister(seed: seed)
        let islands = 10, size = 20, theta = 0.95 / 0.05
        let columns = (0..<loci).map { locus -> MultiallelicColumn in
            let p = locus < high + low ? 0.5 : 0.15 + 0.7 * rng.unifRand()
            var left: [UInt8] = [], right: [UInt8] = []
            for island in 0..<islands {
                let a = rng.gamma(shape: p * theta), b = rng.gamma(shape: (1 - p) * theta)
                let local = locus < high ? (island < islands / 2 ? 0.9 : 0.1) : locus < high + low ? 0.5 : a / (a + b)
                for person in 0..<size {
                    // The same number of copies everywhere, for a locus held in balance.
                    let isBalanced = locus >= high && locus < high + low
                    left.append(isBalanced ? 1 : rng.unifRand() < local ? 1 : 2)
                    right.append(isBalanced ? 2 : rng.unifRand() < local ? 1 : 2)
                    _ = person
                }
            }
            return MultiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), left: left, right: right)
        }
        let people = (0..<islands * size).map { Individual(name: "i\($0)") }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: people, loci: (0..<loci).map {
                var locus = Locus(name: "L\($0)")
                (locus.contig, locus.location) = ("1", UInt(100 * ($0 + 1)))
                return locus
            }, columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: people.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\($0 / size)")])
            }))
    }

    private static let options = AnalysisOptions(iterations: 40_000, seed: 3)

    @Test func neutralLociAreRarelyCalled() throws {
        let analysis = try #require(OutlierAnalysis(dataset: Self.dataset(loci: 800)))
        let outcome = try #require(analysis.run(options: Self.options))
        #expect(outcome.methods == OutlierMethod.allCases)
        #expect(outcome.candidates.count <= 3)
        #expect(abs(outcome.neutralFst - 0.05) < 0.006)
        #expect(abs((outcome.degreesOfFreedom ?? 0) - 9) < 3)
        for method in outcome.methods {
            let share = Double(outcome.loci.count { ($0.findings[method]?.pValue ?? 1) <= 0.05 })
                / Double(outcome.loci.count)
            // Four binomial standard errors either way.
            #expect(abs(share - 0.05) < 0.031, "\(method) \(share)")
        }
    }

    @Test func selectedLociAreFound() throws {
        let analysis = try #require(OutlierAnalysis(dataset: Self.dataset(loci: 400, high: 10, low: 5)))
        let outcome = try #require(analysis.run(options: Self.options))
        for locus in outcome.loci.prefix(10) {
            #expect(locus.calledBy == OutlierMethod.allCases
                    && locus.findings.values.allSatisfy { $0.direction == .high })
        }
        // Only the island model looks for low Fst.
        for locus in outcome.loci[10..<15] {
            #expect(locus.findings[.chiSquare]?.isOutlier == false && locus.findings[.islandModel]?.direction == .low)
        }
        // They don't pull the neutral loci's Fst up with them.
        #expect(abs(outcome.neutralFst - 0.05) < 0.01)
        // The same seed gives the same answer.
        #expect(analysis.run(options: Self.options)?.loci == outcome.loci)
    }

    @Test func fewLociLeaveOnlyTheIslandModel() throws {
        let data = Self.dataset(loci: 40)
        let outcome = try #require(OutlierAnalysis(dataset: data)?.run(options: Self.options))
        #expect(outcome.methods == [.islandModel])
        #expect(outcome.notes.contains { $0.message.contains("chi-square method wasn’t used") })
        #expect(OutlierAnalysis(dataset: data, methods: [.chiSquare]) == nil)
        #expect(OutlierAnalysis(dataset: Self.dataset(loci: 5)) == nil)
    }

    @Test func fittingRecoversAChiSquareFromItsMiddle() throws {
        var rng = RMersenneTwister(seed: 8)
        // Chi-square with 7 degrees of freedom and mean 0.1, and a tail of larger values that isn't part of it.
        let values = (0..<20_000).map { _ in rng.gamma(shape: 3.5) * 2 * 0.1 / 7 }
            + [Double](repeating: 0.9, count: 400)
        let sorted = values.sorted()
        let fit = try #require(TruncatedChiSquare(fitting: values, from: sorted[1000], to: sorted[19_000]))
        #expect(abs(fit.mean - 0.1) < 0.002 && abs(fit.degreesOfFreedom - 7) < 0.4)
        #expect(TruncatedChiSquare(fitting: [Double](repeating: 1, count: 50), from: 0) == nil)
    }

    @Test func differentiationIsUnbiasedWithoutDifferences() throws {
        var rng = RMersenneTwister(seed: 12)
        let loci = (0..<4000).compactMap { _ in
            LocusDifferentiation(copies: (0..<6).map { _ in rng.binomial(size: 12, probability: 0.3) },
                                 sizes: [Int](repeating: 12, count: 6))
        }
        #expect(abs(LocusDifferentiation.fst(over: loci) ?? 1) < 0.004)
    }

    @Test(arguments: ["plot", "position", "table"])
    func theCapabilityShowsThem(output: String) throws {
        let arguments = CapabilityArguments(values: ["output": .text(output), "simulations": .integer(20_000),
                                                     "seed": .integer(1),
                                             "threshold": .number(0.05)])
        let result = try OutlierCapability.perform(Self.dataset(loci: 150, high: 5), arguments,
                                                   context: CapabilityContext(datasetName: "x")).result
        let markdown = result.markdown()
        #expect(result.warnings.contains { $0.contains("suggestions") } && markdown.contains("both methods"))
        #expect(result.tables.last?.columns.first?.name == "locus")
        #expect(markdown.firstMatch(of: /\{[A-Za-z]+\}/) == nil)
    }

    @Test func theLimitsCanBeChanged() throws {
        // Every locus is missing from two of the ten populations.
        let whole = Self.dataset(loci: 60)
        let columns = whole.matrix.columns.map { column in
            let pairs = whole.matrix.individuals.indices.map { $0 < 40 ? nil : column.alleles(at: $0) }
            return MultiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), left: pairs.map { $0?.0 ?? 0 },
                                      right: pairs.map { $0?.1 ?? 0 })
        }
        let data = ImportedDataset(matrix: GenotypeMatrix(individuals: whole.matrix.individuals,
                                                          loci: whole.matrix.loci,
                                                          columns: columns),
                                   parentage: whole.parentage, strata: whole.strata)
        #expect(OutlierAnalysis(dataset: data) == nil)
        let analysis = try #require(OutlierAnalysis(dataset: data, shareOfPopulations: 0.75))
        #expect(analysis.testedCount == 60)
        #expect(analysis.methodsValues(options: Self.options)["limits"]?.contains("at least 75%") == true)
        #expect(try #require(OutlierAnalysis(dataset: whole, leastHeterozygosity: 0.4)).testedCount < 60)
        #expect(OutlierAnalysis(dataset: whole, fewestAdults: 21) == nil)
    }
}
