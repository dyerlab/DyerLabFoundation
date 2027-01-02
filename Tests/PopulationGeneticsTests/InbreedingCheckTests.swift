//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  InbreedingCheckTests.swift
//  PopulationGeneticsTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Testing
@testable import PopulationGenetics

/// Pointing out F_IS to someone who estimated differentiation.
struct InbreedingCheckTests {

    /// Populations with no differentiation, whose heterozygotes fall short by a given share.
    private func dataset(inbreeding: Double, loci: Int = 300) -> ImportedDataset {
        var rng = SplitMix64(seed: 21)
        let individuals = (0..<160).map { Individual(name: "i\($0)") }
        let columns = (0..<loci).map { _ -> BiallelicColumn in
            let q = Double.random(in: 0.3...0.7, using: &rng)
            return BiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), codes: individuals.map { _ in
                let heterozygotes = 2 * q * (1 - q) * (1 - inbreeding), u = Double.random(in: 0..<1, using: &rng)
                return u < heterozygotes ? 2 : u < heterozygotes + q - heterozygotes / 2 ? 3 : 1
            })
        }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: individuals, loci: (0..<loci).map { Locus(name: "L\($0)") },
                                   columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: individuals.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\($0 / 8)")])
            }))
    }

    private func run(_ dataset: ImportedDataset, _ statistic: StructureSpec.Statistic) throws -> StructureResult {
        try #require(StructureAnalysis(spec: StructureSpec(statistic: statistic, level: "Population", permutations: 99,
                                                           seed: 2), dataset: dataset)?.run())
    }

    @Test(arguments: [-0.15, 0.15])
    func aDepartureIsPointedOut(inbreeding: Double) throws {
        let data = dataset(inbreeding: inbreeding)
        let phi = try run(data, .phiGeneCopies), theta = try run(data, .theta)
        let remark = try #require(phi.report.notes.first { $0.message.contains("F_IS") }?.message)
        #expect(remark.contains(inbreeding < 0 ? "more heterozygotes" : "fewer heterozygotes"))
        // θ is offered where it differs, and only there.
        #expect(remark.contains(AnalysisReport.number(try #require(theta.statistic))))
        let other = try #require(theta.report.notes.first { $0.message.contains("F_IS") }?.message)
        #expect(!other.contains("gene copies"))

        // As its help says, the null of Φ_ST is off 0 by about F_IT / 2n, and that of θ isn't.
        func center(_ result: StructureResult) throws -> Double {
            let values = try #require(result.distribution?.values)
            return values.reduce(0, +) / Double(values.count)
        }
        #expect(abs(try center(phi) - inbreeding / 16) < 0.002)
        #expect(abs(try center(theta)) < 0.001)
    }

    @Test func randomMatingIsnt() throws {
        #expect(try run(dataset(inbreeding: 0), .phiGeneCopies).report.notes
                .allSatisfy { !$0.message.contains("F_IS") })
        // Too few loci to tell.
        #expect(try run(dataset(inbreeding: 0.3, loci: 3), .phiGeneCopies).report.notes.isEmpty)
    }

    /// Φ_ST of genotypes is 2θ / (2θ + (1 − θ)(1 + F_IS)), so F_IS lowers it, and its null centers on 0.
    @Test(arguments: [-0.15, 0, 0.15])
    func phiOfGenotypesFollowsFromThetaAndFIS(inbreeding: Double) throws {
        let data = dataset(inbreeding: inbreeding), result = try run(data, .phiGenotypes), theta = try run(data, .theta)
        let t = try #require(theta.rows[0].statistic), f = try #require(theta.rows[1].statistic)
        #expect(abs(try #require(result.statistic) - 2 * t / (2 * t + (1 - t) * (1 + f))) < 0.002)
        let null = try #require(result.distribution?.values)
        #expect(abs(null.reduce(0, +) / Double(null.count)) < 0.002)
        let remark = result.report.notes.first { $0.message.contains("F_IS") }?.message
        #expect(remark?.contains(inbreeding < 0 ? "raises it" : "lowers it") ?? (inbreeding == 0))
    }

    @Test func theValueIsWeirAndCockerhams() throws {
        let data = dataset(inbreeding: 0.1, loci: 40)
        let analysis = try #require(StructureAnalysis(spec: StructureSpec(statistic: .theta, level: "Population"),
                                                      dataset: data))
        var workspace = analysis.data.makeWorkspace()
        let observed = analysis.evaluate(analysis.data.partition, workspace: &workspace)
        let check = try #require(InbreedingCheck(observed.loci))
        #expect(abs(check.value - (observed.total?.value(.fIS) ?? .nan)) < 1e-12)
        #expect(check.standardError > 0 && check.standardError < 0.05)
    }
}
