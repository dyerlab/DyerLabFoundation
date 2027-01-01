//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StructureSharesTests.swift
//  PopulationGeneticsTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Testing
@testable import PopulationGenetics

/// The fast ways of permuting Φ_ST and θ give what counting everything at every locus gives.
struct StructureSharesTests {

    private static let statistics: [StructureSpec.Statistic] = [.phiGeneCopies, .phiGenotypes, .theta]

    /// Loci of two to five alleles in uneven strata.
    private func loci(missing: Bool) -> StructureLoci {
        var rng = SplitMix64(seed: 5)
        let partition = (0..<60).map { $0 < 7 ? 0 : $0 < 30 ? 1 : $0 < 34 ? 2 : 3 }
        let loci = (0..<40).map { l -> StructureLoci.Locus in
            let alleles = 2 + l % 4
            var units: [Int] = [], first: [UInt8] = [], second: [UInt8] = []
            for unit in partition.indices where !missing || Int.random(in: 0..<10, using: &rng) > 0 {
                units.append(unit)
                // Allele 1 is commoner in some strata than others.
                func allele() -> UInt8 {
                    Int.random(in: 0..<5, using: &rng) < partition[unit] ? 1
                        : UInt8.random(in: 1...UInt8(alleles), using: &rng)
                }
                first.append(allele())
                second.append(allele())
            }
            return StructureLoci.Locus(name: "L\(l)", alleleSlots: Int(max(first.max()!, second.max()!)) + 1,
                                       units: units, genotypes: .diploid(first: first, second: second))
        }
        return StructureLoci(loci: loci, partition: partition, strata: ["a", "b", "c", "d"])
    }

    /// The share as `StructureAnalysis` estimates it, from every statistic at every locus.
    private func reference(_ data: StructureLoci, _ statistic: StructureSpec.Statistic, _ partition: [Int]) -> Double {
        var workspace = data.makeWorkspace()
        return data.components(partition: partition, workspace: &workspace).compactMap { $0 }
            .reduce(nil as LocusComponents?) { sum, next in sum.map { $0 + next } ?? next }?
            .parts(statistic)?.amongShare ?? .nan
    }

    private func permutations(_ data: StructureLoci, _ count: Int) -> [[Int]] {
        var rng = SplitMix64(seed: 9)
        return [data.partition] + (0..<count).map { _ in data.partition.shuffled(using: &rng) }
    }

    @Test(arguments: statistics, [false, true])
    func countingIsExact(statistic: StructureSpec.Statistic, missing: Bool) {
        let data = loci(missing: missing)
        let shares = StructureShares(data, statistic: statistic, matrix: false)
        for partition in permutations(data, 20) {
            let share = shares.share(partition)
            #expect(share == reference(data, statistic, partition) && share.isFinite)
        }
    }

    @Test(arguments: [StructureSpec.Statistic.phiGeneCopies, .phiGenotypes])
    func theMatrixAgrees(statistic: StructureSpec.Statistic) {
        let data = loci(missing: false)
        let shares = StructureShares(data, statistic: statistic, matrix: true)
        #expect(shares.usesMatrix)
        for partition in permutations(data, 20) {
            #expect(abs(shares.share(partition) - reference(data, statistic, partition)) < 1e-12)
        }
    }

    @Test func theMatrixIsOnlyForLargeCompleteData() {
        #expect(!StructureShares(loci(missing: true), statistic: .phiGeneCopies, matrix: true).usesMatrix)
        #expect(!StructureShares(loci(missing: false), statistic: .theta, matrix: true).usesMatrix)
        #expect(!StructureShares(loci(missing: false), statistic: .phiGeneCopies).usesMatrix)
        var large = loci(missing: false)
        large = StructureLoci(loci: (0..<420).flatMap { _ in large.loci }, partition: large.partition,
                              strata: large.strata)
        let shares = StructureShares(large, statistic: .phiGeneCopies)
        // 60 × 16,800 genotypes, over several blocks of loci.
        #expect(shares.usesMatrix)
        #expect(abs(shares.share(large.partition) - reference(large, .phiGeneCopies, large.partition)) < 1e-12)
    }

    @Test func theTestIsTheSerialOne() throws {
        let dataset = try ExampleDataset.arapatPopulations.load()
        for statistic in Self.statistics {
            let spec = StructureSpec(statistic: statistic, level: "Population", permutations: 199, seed: 12)
            let analysis = try #require(StructureAnalysis(spec: spec, dataset: dataset))
            let serial = Resampling.permutationTest(labels: analysis.data.partition, iterations: 199, seed: 12,
                                                    tag: analysis.tag) { reference(analysis.data, statistic, $0) }
            var estimates: [StructureResult] = []
            let result = try #require(analysis.run(estimated: { estimates.append($0) }, observing: { _, _ in true }))
            #expect(result.distribution == serial)
            #expect(result.pValue == serial.pValue())
            // The estimates come once, untested, and are those of the finished table.
            #expect(estimates.count == 1 && estimates.first?.pValue == nil)
            #expect(estimates.first?.statistic == result.statistic)
        }
    }
}
