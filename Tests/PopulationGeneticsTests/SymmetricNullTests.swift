//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullTests.swift
//  PopulationGeneticsTests
//
//  The design-matched symmetric null, effective-size tuning, diagnostics and Wright-Fisher simulation
//  against gstudio's popgraph_null(), tune_Ne(), popgraph_diagnostics(), wf_frequencies() and
//  wf_genotypes() (Fixtures/generate_symmetric_null_fixtures.R).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Graph
import Matrix
@testable import PopulationGenetics

struct SymmetricNullTests {

    struct Statistics: Decodable {
        let dR2: Double?, R2_cGD: Double?, slope_ratio: Double?, r_S: Double?, degree_share: Double?
        let n_comp: Int, cor_S_S0: Double?, var_degree: Double, max_mean_degree: Double
    }
    struct Null: Decodable {
        let dR2: [Double?], R2_cGD: [Double?], slope_ratio: [Double?], r_S: [Double?], degree_share: [Double?]
        let n_comp: [Int], cor_S_S0: [Double?], var_degree: [Double?], max_mean_degree: [Double?]
        let gst: [Double], hs: [Double]
    }
    struct Structure: Decodable { let degree_share: Double?, cor_S_S0: Double?, var_degree: Double? }
    struct Run: Decodable {
        let seed: UInt64, nsim: Int, ngen: Int, observed: Statistics, null: Null
        let cutoff: Double, connected: Double?, pDeltaR2: Double?, pSourceSink: Double?, falsePositives: Double
        let structure: Structure, hsObserved: [Double], hsNull: [Double], m: Double?, scale: Double?, target: Double
    }
    struct Tuning: Decodable {
        let seed: UInt64, Ne: [Int], m: Double, hsNull: [Double], slopeObserved: Double, target: Double
        let slopes: [Double], errors: [Double], correlations: [Double], rates: [Double], gst: [Double]
    }
    struct WrightFisher: Decodable {
        let seed: Int, A: [[Double]], B: [[Double]], genotypes: [String], strata: [String]
    }
    struct Strata: Decodable {
        let Stratum: [String], n: [Int], Hs: [Double], nHs: [Double], nHs_mean: [Double], nHs_min: [Double]
        let polymorphic: [Int], alleles: [Double]
    }
    struct Design: Decodable {
        let strata: Int, individuals: Int, loci: Int, polymorphic: Int, alleles_median: Double, gst: Double, hs: Double
    }
    struct GraphSummary: Decodable {
        let edges: Int, components: Int, largest: Int, mean_degree: Double, leaves: Int, degree_share: Double
        let cor_S_S0: Double
    }
    struct Allocation: Decodable { let strata: Int, per_stratum: Int }
    struct Diagnostics: Decodable {
        let strata: Strata, design: Design, graph: GraphSummary, falconer: Allocation, status: [String?]
    }
    struct Fixtures: Decodable {
        let rows: [Int]
        let populations: [String], axis: [Double], sizes: [Double], distance: [[Double]], stepping: [[Double]]
        let kernel: Run, perStratum: Run, migration: Run, gradient: Tuning, site: Tuning
        let wrightFisher: WrightFisher, diagnostics: Diagnostics
    }

    /// The fixture's genotypes and strata, with each stratum's position.
    private struct Data {
        let fixtures: Fixtures, matrix: GenotypeMatrix, groups: [String], axis: [String: Double]

        init() throws {
            fixtures = try FixtureGenotypes.expected(Fixtures.self, from: "symmetric_null_fixtures.json")
            let (all, populations) = try FixtureGenotypes.load("arapat")
            matrix = all.subset(individuals: fixtures.rows)
            groups = fixtures.rows.map { populations[$0] }
            axis = Dictionary(uniqueKeysWithValues: zip(fixtures.populations, fixtures.axis))
        }

        func named(_ rows: [[Double]]) -> Matrix {
            let result = Matrix(rows.count, rows.count, rows.flatMap { $0 })
            result.rowNames = fixtures.populations
            result.colNames = fixtures.populations
            return result
        }
    }

    private func isClose(_ a: Double?, _ b: Double?, _ tolerance: Double = 1e-7) -> Bool {
        switch (a.flatMap { $0.isNaN ? nil : $0 }, b) {
        case (nil, nil): true
        case (let a?, let b?): abs(a - b) <= tolerance * max(1, abs(b))
        default: false
        }
    }

    private func areClose(_ a: [Double?], _ b: [Double?], _ tolerance: Double = 1e-7) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { isClose($0, $1, tolerance) }
    }

    /// Compares a run with R's, replicate by replicate.
    private func check(_ analysis: SymmetricNullAnalysis, _ expected: Run) throws {
        let run = try #require(analysis.perform(options: .init(iterations: expected.nsim, seed: expected.seed)))
        let result = run.outcome, null = result.replicates.map(\.statistics)
        #expect(isClose(result.observed.deltaR2, expected.observed.dR2))
        #expect(isClose(result.observed.sourceSinkCorrelation, expected.observed.r_S))
        #expect(isClose(result.observed.degreeShare, expected.observed.degree_share))
        #expect(result.observed.components == expected.observed.n_comp)
        #expect(isClose(result.observed.degreeVariance, expected.observed.var_degree))
        #expect(isClose(result.observed.maximumOverMeanDegree, expected.observed.max_mean_degree))
        #expect(areClose(result.replicates.map(\.gst), expected.null.gst))
        #expect(areClose(result.replicates.map(\.hs), expected.null.hs))
        #expect(areClose(null.map { $0?.deltaR2 }, expected.null.dR2, 1e-6))
        #expect(areClose(null.map { $0?.r2CGD }, expected.null.R2_cGD, 1e-6))
        #expect(areClose(null.map { $0?.slopeRatio }, expected.null.slope_ratio, 1e-5))
        #expect(areClose(null.map { $0?.sourceSinkCorrelation }, expected.null.r_S))
        #expect(areClose(null.map { $0?.degreeShare }, expected.null.degree_share))
        #expect(areClose(null.map { $0?.degreeScoreCorrelation }, expected.null.cor_S_S0))
        #expect(null.map { $0?.components } == expected.null.n_comp)
        #expect(isClose(result.cutoff, expected.cutoff) && isClose(result.connectedCutoff, expected.connected))
        #expect(isClose(result.pValue, expected.pDeltaR2) && isClose(result.sourceSinkPValue, expected.pSourceSink))
        #expect(isClose(result.falsePositiveRate, expected.falsePositives))
        #expect(isClose(result.percentile(of: \.degreeShare), expected.structure.degree_share))
        #expect(isClose(result.percentile(of: \.degreeScoreCorrelation), expected.structure.cor_S_S0))
        #expect(isClose(result.percentile(of: \.degreeVariance), expected.structure.var_degree))
        #expect(areClose(result.strata.map(\.observedDiversity), expected.hsObserved))
        #expect(areClose(result.strata.map(\.simulatedDiversity), expected.hsNull))
        #expect(isClose(result.tuning.migrationRate, expected.m) && isClose(result.tuning.kernelScale, expected.scale))
        #expect(isClose(result.tuning.targetGst, expected.target))
        #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
    }

    @Test func tunedKernelMatchesGstudio() throws {
        let data = try Data(), expected = data.fixtures.kernel
        let analysis = try #require(SymmetricNullAnalysis(matrix: data.matrix, strata: data.groups, axis: data.axis,
                                                          effectiveSizes: .uniform(15), generations: expected.ngen,
                                                          pilotReplicates: 4))
        try check(analysis, expected)
    }

    @Test func unequalSizesAndDistancesMatchGstudio() throws {
        let data = try Data(), expected = data.fixtures.perStratum
        let distances = data.named(data.fixtures.distance)
        let forward = data.named(data.fixtures.axis.map { a in data.fixtures.axis.map { $0 > a ? 1 : 0 } })
        let sizes = Dictionary(uniqueKeysWithValues: zip(data.fixtures.populations, data.fixtures.sizes))
        let analysis = try #require(SymmetricNullAnalysis(
            matrix: data.matrix, strata: data.groups, axis: data.axis, distances: distances, forward: forward,
            effectiveSizes: .perStratum(sizes), generations: expected.ngen, kernelDistances: distances,
            pilotReplicates: 4))
        try check(analysis, expected)
    }

    @Test func suppliedMigrationMatchesGstudio() throws {
        let data = try Data(), expected = data.fixtures.migration
        let stepping = data.named(data.fixtures.stepping)
        let analysis = try #require(SymmetricNullAnalysis(matrix: data.matrix, strata: data.groups, axis: data.axis,
                                                          generations: expected.ngen, migration: stepping))
        #expect(analysis.notes.isEmpty)
        try check(analysis, expected)
    }

    private func check(_ profile: EffectiveSizeProfile, _ expected: Tuning) throws {
        let data = try Data()
        let result = try #require(EffectiveSizeTuning(matrix: data.matrix, strata: data.groups, axis: data.axis,
                                                      profile: profile, meanSize: 15, generations: 30,
                                                      replicates: 10, pilotReplicates: 4, seed: expected.seed))
        #expect(result.best.sizes == expected.Ne)
        #expect(isClose(result.best.migrationRate, expected.m) && isClose(result.targetGst, expected.target))
        #expect(areClose(result.best.diversity, expected.hsNull))
        #expect(isClose(result.observedSlope, expected.slopeObserved))
        #expect(areClose(result.candidates.map(\.slope), expected.slopes))
        #expect(areClose(result.candidates.map(\.relativeError), expected.errors))
        #expect(areClose(result.candidates.map(\.correlation), expected.correlations))
        #expect(areClose(result.candidates.map(\.migrationRate), expected.rates))
        #expect(areClose(result.candidates.map(\.gst), expected.gst))
        #expect(result.effectiveSizes.values(for: result.strata) == expected.Ne)
    }

    @Test func gradientOfSizesMatchesGstudio() throws {
        try check(.gradient(grid: [0, 0.75, 1.5]), Data().fixtures.gradient)
    }

    @Test func sizesPerStratumMatchGstudio() throws {
        try check(.perStratum(iterations: 4, bounds: 5...500), Data().fixtures.site)
    }

    @Test func wrightFisherMatchesGstudio() throws {
        let data = try Data(), expected = data.fixtures.wrightFisher
        var rng = RMersenneTwister(seed: expected.seed)
        let start = [SimulatedLocus(name: "A", alleles: ["a", "b", "c"], frequencies: [[0.5, 0.3, 0.2]]),
                     SimulatedLocus(name: "B", alleles: ["x", "y"], frequencies: [[0.9, 0.1]])]
        let stepping = data.named(data.fixtures.stepping)
        let simulated = try #require(WrightFisherSimulation(initial: start, migration: stepping, effectiveSizes: [50],
                                                            generations: 25, using: &rng))
        #expect(simulated.strata == data.fixtures.populations)
        #expect(areClose(simulated.loci[0].frequencies.flatMap { $0 }, expected.A.flatMap { $0 }, 1e-12))
        #expect(areClose(simulated.loci[1].frequencies.flatMap { $0 }, expected.B.flatMap { $0 }, 1e-12))
        let sample = try #require(simulated.genotypes(sizes: [12], using: &rng))
        #expect(sample.strata == expected.strata)
        let column = sample.matrix.columns[0]
        let genotypes = sample.strata.indices.map { row -> String in
            guard let pair = column.alleles(at: row) else { return "" }
            return [pair.0, pair.1].map { column.codebook.label(for: $0) }.sorted().joined(separator: ":")
        }
        #expect(genotypes == expected.genotypes)
        #expect(WrightFisherSimulation(initial: start, migration: Matrix(3, 3, 0.5), effectiveSizes: [50],
                                       generations: 5, using: &rng) == nil)
    }

    @Test func diagnosticsMatchGstudio() throws {
        let data = try Data(), expected = data.fixtures.diagnostics
        let result = try #require(PopulationGraphDiagnostics(matrix: data.matrix, strata: data.groups))
        #expect(result.strata.map(\.stratum) == expected.strata.Stratum)
        #expect(result.strata.map(\.sampleSize) == expected.strata.n)
        #expect(areClose(result.strata.map(\.diversity), expected.strata.Hs))
        #expect(areClose(result.strata.map(\.medianHeterozygotes), expected.strata.nHs))
        #expect(areClose(result.strata.map(\.meanHeterozygotes), expected.strata.nHs_mean))
        #expect(areClose(result.strata.map(\.minimumHeterozygotes), expected.strata.nHs_min))
        #expect(result.strata.map(\.polymorphicLoci) == expected.strata.polymorphic)
        #expect(areClose(result.strata.map(\.alleles), expected.strata.alleles))
        #expect(result.locusCount == expected.design.loci && result.polymorphicLoci == expected.design.polymorphic)
        #expect(isClose(result.gst, expected.design.gst) && isClose(result.hs, expected.design.hs))
        #expect(isClose(result.medianAlleles, expected.design.alleles_median))
        #expect(result.edgeCount == expected.graph.edges && result.leaves == expected.graph.leaves)
        #expect(result.componentSizes.count == expected.graph.components)
        #expect(result.componentSizes.first == expected.graph.largest)
        #expect(isClose(result.meanDegree, expected.graph.mean_degree))
        #expect(isClose(result.degreeShare, expected.graph.degree_share))
        #expect(isClose(result.degreeScoreCorrelation, expected.graph.cor_S_S0))
        #expect(result.optimalAllocation?.strata == expected.falconer.strata)
        #expect(result.optimalAllocation?.perStratum == expected.falconer.per_stratum)
        #expect(result.warnings.count == expected.status.count { $0 == "warn" })
        #expect(result.checks.count { $0.status == .ok } == expected.status.count { $0 == "ok" })
    }

    @Test func aSubsetKeepsItsGenotypes() {
        let codebook = AlleleCodebook(alleles: ["A", "T"])
        let matrix = GenotypeMatrix(
            individuals: ["a", "b", "c"].map { Individual(name: $0) }, loci: [Locus(name: "L"), Locus(name: "M")],
            columns: [BiallelicColumn(codebook: codebook, codes: [1, 0, 2]),
                      MultiallelicColumn(codebook: codebook, left: [1, 0, 2], right: [2, 0, 2])])
        let subset = matrix.subset(individuals: [2, 1])
        #expect(subset.individuals.map(\.name) == ["c", "b"])
        #expect(subset.columns[0].markerType == .biallelicSNP && subset.columns[0].alleles(at: 0)! == (1, 2))
        #expect(subset.columns[1].alleles(at: 0)! == (2, 2))
        #expect(subset.columns.allSatisfy { $0.isEmpty(at: 1) })
    }

    @Test func unusableInputIsRejected() throws {
        let data = try Data()
        func make(axis: [String: Double]? = nil, sizes: EffectiveSizes = .uniform(100), migration: Matrix? = nil)
            -> SymmetricNullAnalysis? {
            SymmetricNullAnalysis(matrix: data.matrix, strata: data.groups, axis: axis ?? data.axis,
                                  effectiveSizes: sizes, generations: 5, migration: migration)
        }
        #expect(make(axis: [:]) == nil)
        #expect(make(sizes: .uniform(0)) == nil)
        #expect(make(sizes: .perStratum(["nowhere": 10])) == nil)
        #expect(make(migration: Matrix(2, 2, 0.5)) == nil)
        #expect(make()?.run(options: .init(iterations: 0, seed: 1)) == nil)
        #expect(PopulationGraphDiagnostics(matrix: data.matrix, strata: data.groups.map { _ in "A" }) == nil)
    }
}
