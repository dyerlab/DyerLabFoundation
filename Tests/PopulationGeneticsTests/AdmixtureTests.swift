//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureTests.swift
//  PopulationGeneticsTests
//
//  Admixture proportions against gstudio's genetic_admixture() (Fixtures/generate_admixture_fixtures.R) and
//  against known ancestry.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Matrix
@testable import PopulationGenetics

struct AdmixtureTests {

    struct Maximum: Decodable {
        let K: Int, seed: UInt64, q: [[Double?]], loglik: Double, starts: [Double], iterations: Int
        let loci: [String], alleles: [String], frequencies: [Double]
    }
    struct Posterior: Decodable {
        let q: [[Double?]], alpha: Double, lnPD: Double
    }
    struct Fixtures: Decodable { let em: [Maximum]; let gibbs: [Posterior] }

    @Test func maximumLikelihoodMatchesGstudio() throws {
        let (matrix, _) = try FixtureGenotypes.load("arapat")
        for expected in try FixtureGenotypes.expected(Fixtures.self, from: "admixture_fixtures.json").em {
            let analysis = try #require(AdmixtureAnalysis(matrix: matrix, clusters: expected.K,
                                                          method: .expectationMaximization(starts: 4)))
            let run = try #require(analysis.perform(options: AnalysisOptions(seed: expected.seed)))
            let outcome = run.outcome
            guard case .maximumLikelihood(let starts, let iterations, let converged) = outcome.fit else {
                Issue.record("not a maximum-likelihood fit")
                return
            }
            #expect(converged && abs(iterations - expected.iterations) <= 2)
            for (a, b) in zip(starts, expected.starts) { #expect(abs(a - b) < 1e-5) }
            #expect(abs(outcome.logLikelihood - expected.loglik) < 1e-5)
            for (row, r) in zip(outcome.proportions, expected.q) {
                for (a, b) in zip(row ?? [], r) { #expect(abs(a - (b ?? .nan)) < 1e-4) }
            }
            #expect(outcome.frequencies.map(\.locus) == expected.loci)
            #expect(outcome.frequencies.map(\.allele) == expected.alleles)
            for (a, b) in zip(outcome.frequencies, expected.frequencies) { #expect(abs(a.frequency - b) < 1e-4) }
            #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
        }
    }

    /// The posterior has several modes and a chain stays near one, so each chain is compared with the nearest of R's.
    @Test(arguments: [1, 3, 7]) func theSamplerFindsGstudiosModes(seed: UInt64) throws {
        let (matrix, _) = try FixtureGenotypes.load("arapat")
        let expected = try FixtureGenotypes.expected(Fixtures.self, from: "admixture_fixtures.json").gibbs
        let analysis = try #require(AdmixtureAnalysis(matrix: matrix, clusters: 3,
                                                      method: .gibbs(burnIn: 300, iterations: 700)))
        let run = try #require(analysis.perform(options: AnalysisOptions(seed: seed)))
        let distances = expected.map { chain in
            var squares = 0.0, count = 0.0
            for (row, r) in zip(run.outcome.proportions, chain.q) {
                for (a, b) in zip(row ?? [], r) {
                    squares += pow(a - (b ?? .nan), 2)
                    count += 1
                }
            }
            return sqrt(squares / count)
        }
        // Chains of R's that share a mode differ by 0.02 to 0.05.
        #expect((distances.min() ?? 1) < 0.06)
        guard case .posterior(let alpha, let evidence, let trace) = run.outcome.fit else {
            Issue.record("not a posterior")
            return
        }
        #expect((0.005...0.04).contains(alpha))
        let evidences = expected.map(\.lnPD)
        #expect(evidence > (evidences.min() ?? 0) - 40 && evidence < (evidences.max() ?? 0) + 40)
        #expect(trace.count == 1000 && run.outcome.standardDeviations != nil)
        #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
    }

    /// Twenty individuals from each of two clusters and twenty with half their ancestry from each.
    private func mixture(loci: Int) -> (matrix: GenotypeMatrix, ancestry: [Double]) {
        var rng = RMersenneTwister(seed: 1)
        let p = [0.45, 0.45, 0.05, 0.05]
        let ancestry: [Double] = (0..<60).map { [1, 0, 0.5][$0 / 20] }
        let codebook = AlleleCodebook(alleles: ["1", "2", "3", "4"])
        let columns = (0..<loci).map { _ -> any GenotypeColumn in
            func draw() -> [UInt8] {
                ancestry.map { q -> UInt8 in
                    let cluster: [Double] = rng.unifRand() < q ? p : p.reversed()
                    return UInt8(rng.sampleIndices(size: 1, probabilities: cluster)[0] + 1)
                }
            }
            return MultiallelicColumn(codebook: codebook, left: draw(), right: draw())
        }
        return (GenotypeMatrix(individuals: ancestry.indices.map { Individual(name: "\($0)") },
                               loci: (0..<loci).map { Locus(name: "L\($0)") }, columns: columns), ancestry)
    }

    @Test(arguments: [AdmixtureMethod.expectationMaximization(), .gibbs(burnIn: 200, iterations: 400)])
    func knownAncestryIsRecovered(method: AdmixtureMethod) throws {
        let (matrix, ancestry) = mixture(loci: 20)
        let outcome = try #require(AdmixtureAnalysis(matrix: matrix, method: method)?.run(options: .init(seed: 2)))
        let first = outcome.proportions.map { $0?[0] ?? .nan }
        func error(_ q: [Double]) -> Double {
            sqrt(zip(q, ancestry).reduce(0) { $0 + pow($1.0 - $1.1, 2) } / Double(q.count))
        }
        #expect(min(error(first), error(first.map { 1 - $0 })) < 0.1)       // cluster labels are arbitrary
        #expect(outcome.meanAncestry[0] >= outcome.meanAncestry[1])
        let sums = Dictionary(grouping: outcome.frequencies) { "\($0.cluster) \($0.locus)" }
        #expect(sums.values.allSatisfy { abs($0.reduce(0) { $0 + $1.frequency } - 1) < 1e-9 })
    }

    @Test func oneClusterAndMissingIndividuals() throws {
        let (matrix, _) = mixture(loci: 3)
        let untyped = GenotypeMatrix(
            individuals: matrix.individuals + [Individual(name: "none")], loci: matrix.loci,
            columns: matrix.columns.map { column in
                let pairs = (0..<column.count).map { column.alleles(at: $0) ?? (0, 0) } + [(0, 0)]
                return MultiallelicColumn(codebook: column.codebook, left: pairs.map(\.0), right: pairs.map(\.1))
            })
        let outcome = try #require(AdmixtureAnalysis(matrix: untyped, clusters: 1)?.run(options: .init()))
        #expect(outcome.proportions.dropLast().allSatisfy { abs(($0?[0] ?? 0) - 1) < 1e-12 })
        #expect(outcome.proportions.last == .some(nil))
        #expect(AdmixtureAnalysis(matrix: matrix, clusters: 0) == nil)
        #expect(AdmixtureAnalysis(matrix: matrix, method: .gibbs(alpha: 0)) == nil)
    }
}
