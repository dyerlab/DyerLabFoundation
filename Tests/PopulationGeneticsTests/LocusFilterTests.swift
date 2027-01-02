//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusFilterTests.swift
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

/// Filtering loci by their values, and saying when small samples explain θ.
struct LocusFilterTests {

    /// SNPs in some populations. Each locus is the count of the second allele in each individual, `nil` if missing.
    private func dataset(sizes: [Int], _ loci: [[Int?]]) -> ImportedDataset {
        let owners = sizes.enumerated().flatMap { [Int](repeating: $0, count: $1) }
        let people = owners.indices.map { Individual(name: "i\($0)") }
        let columns = loci.map { counts in
            MultiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]),
                               left: counts.map { $0.map { $0 == 2 ? 2 : 1 } ?? 0 },
                               right: counts.map { $0.map { $0 > 0 ? 2 : 1 } ?? 0 })
        }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: people, loci: loci.indices.map { Locus(name: "L\($0)") },
                                   columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: people.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\(owners[$0])")])
            }))
    }

    /// Two populations of ten, with MAF 0, 0.05, 0.25 and 0.5, the last fixed for a different allele in each.
    private var four: ImportedDataset {
        func locus(_ first: [Int], _ second: [Int]) -> [Int?] {
            (first + [Int](repeating: 0, count: 10 - first.count) + second
             + [Int](repeating: 0, count: 10 - second.count))
        }
        return dataset(sizes: [10, 10], [locus([], []), locus([1], [1]), locus([1, 1, 1, 1, 1], [1, 1, 1, 1, 1]),
                                         locus([Int](repeating: 2, count: 10), [])])
    }

    private func filter(_ data: ImportedDataset, _ action: String, _ quantity: String, _ comparison: String,
                        _ value: Double, _ upper: Double? = nil) throws -> [String] {
        var values: [String: ParameterValue] = ["action": .text(action), "quantity": .text(quantity),
                                                "comparison": .text(comparison), "value": .number(value)]
        values["upper"] = upper.map(ParameterValue.number)
        let output = try FilterLociCapability.perform(data, CapabilityArguments(values: values),
                                                      context: CapabilityContext(datasetName: "x"))
        let made = try #require(output.dataset?.content as? ImportedDataset)
        return made.matrix.loci.map(\.name)
    }

    @Test func lociAreKeptOrRemovedByMAF() throws {
        #expect(try filter(four, "keep", "MAF", "greater_than", 0.05) == ["L2", "L3"])
        #expect(try filter(four, "keep", "MAF", "at_least", 0.05) == ["L1", "L2", "L3"])
        #expect(try filter(four, "remove", "MAF", "at_most", 0) == ["L1", "L2", "L3"])
        #expect(try filter(four, "keep", "MAF", "between", 0.3, 0.01) == ["L1", "L2"])
    }

    @Test func aLocusWithNoThetaIsRemovedOnlyByKeeping() throws {
        // L0 doesn't vary, so it has no θ; L3's is 1.
        #expect(try filter(four, "remove", "theta", "greater_than", 0.9) == ["L0", "L1", "L2"])
        #expect(try filter(four, "keep", "theta", "greater_than", 0.9) == ["L3"])
    }

    @Test func aConditionThatChoosesNothingIsRefused() {
        #expect(throws: RequestProblem.self) { try filter(four, "keep", "MAF", "greater_than", 0.5) }
        #expect(throws: RequestProblem.self) { try filter(four, "keep", "MAF", "at_least", 0) }
        #expect(throws: RequestProblem.self) { try filter(four, "keep", "MAF", "between", 0.1) }
    }

    // MARK: - Small samples

    /// Loci with a rare allele seen in one adult: the last population's only one, heterozygous or homozygous in turn.
    private func rare(sizes: [Int], missing: Bool = false) -> ImportedDataset {
        let count = sizes.reduce(0, +), last = sizes.last ?? 0
        return dataset(sizes: sizes, (0..<40).map { locus in
            (0..<count).map { person in
                if person == count - last { return locus.isMultiple(of: 2) ? 1 : 2 }
                return missing && person > count - last ? nil : 0
            }
        })
    }

    private func check(_ data: ImportedDataset) throws -> LocusExtremes {
        LocusExtremes(try #require(StructureAnalysis(
            spec: StructureSpec(table: .perLocus, columns: [.theta], level: "Population"), dataset: data)).data)
    }

    private func notes(_ data: ImportedDataset, _ statistic: String = "theta") throws -> [String] {
        try GeneticStructureCapability.perform(
            data, CapabilityArguments(values: ["statistics": .list([statistic]), "by": .text("locus")]),
            context: CapabilityContext(datasetName: "x")).result.notes.map(\.text)
    }

    @Test func aPopulationOfOneGivesOneAndAHalf() throws {
        let data = rare(sizes: [20, 20, 20, 20, 20, 1]), check = try check(data)
        #expect(check.fixed == 20 && check.half == 20 && check.fixedBySmallSamples == 20
                && check.halfBySmallSamples == 20)
        let notes = try notes(data)
        #expect(notes.contains { $0.contains("θ is 1 at 20 loci") && $0.contains("“filter loci where theta < 1”") })
        #expect(notes.contains {
            $0.contains("0.56) at 20 loci") && $0.contains("(p5): “filter populations where N > 4”")
        })
        // Only what was asked about is remarked on, in its own terms.
        let gst = try self.notes(data, "gst")
        #expect(gst.contains { $0.contains("filter loci where Gst < 1") } && !gst.contains { $0.contains("0.56") })
    }

    @Test func missingGenotypesDoTheSame() throws {
        let notes = try notes(rare(sizes: [20, 20, 20, 20, 20, 10], missing: true))
        #expect(notes.contains { $0.contains("genotypes are missing") && $0.contains("remove loci where theta") })
    }

    @Test func fixedDifferencesInGoodSamplesArentPutDownToThem() throws {
        let fixed = [Int](repeating: 0, count: 20) + [Int](repeating: 2, count: 20)
        let data = dataset(sizes: [20, 20], [[Int?]](repeating: fixed, count: 30))
        #expect(try check(data).fixed == 30 && check(data).fixedBySmallSamples == 0)
        let notes = try notes(data)
        #expect(notes.count { $0.contains("fixed differences") && !$0.contains("fewer than") } == 1)
    }

    // MARK: - More than two alleles

    @Test func theMinorAlleleIsTheSecondMostCommon() throws {
        var frequencies = AlleleFrequencies(alleleSlots: 4)
        for (a, b) in [(1, 1), (1, 1), (1, 2), (2, 2), (3, 1)] as [(UInt8, UInt8)] {
            frequencies.add(left: a, right: b)
        }
        #expect(frequencies.MAF == 0.3)
        var two = AlleleFrequencies(alleleSlots: 3)
        for index in 0..<20 { two.add(left: 1, right: index < 2 ? 2 : 1) }
        #expect(two.MAF == 0.05 && abs(two.Ae - 1.105) < 0.0005)
    }

    @Test func otherStatisticsAndFixedDifferences() throws {
        #expect(try filter(four, "keep", "gst", "less_than", 1) == ["L1", "L2"])
        #expect(try filter(four, "keep", "theta", "less_than", 1) == ["L1", "L2"])
        // The same loci as MAF over 0.05.
        #expect(try filter(four, "keep", "Ae", "greater_than", 1.106) == ["L2", "L3"])
    }
}
