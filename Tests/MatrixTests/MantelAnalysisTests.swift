//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MantelAnalysisTests.swift
//  MatrixTests
//
//  vegan parity cases come from Fixtures/generate_mantel_fixtures.R.
//
//  Created by Rodney Dyer on 2026.11.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix

struct MantelAnalysisTests {

    private struct MantelFixture: Decodable {
        let n: Int
        let seed: Int
        let method: String
        let permutations: Int
        let predictor: [[Double]]
        let response: [[Double]]
        let statistic: Double
        let perm: [Double]
        let signif: Double
    }

    private func loadFixtures() throws -> [String: MantelFixture] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/mantel_fixtures.json")
        return try JSONDecoder().decode([String: MantelFixture].self, from: Data(contentsOf: url))
    }

    private enum TestMeasure: PairwiseMeasure {
        static let columnName = "Test"
    }

    /// Five units on a line; distances are |i − j|, response is distance squared.
    private let line: [[Double]] = (0..<5).map { i in (0..<5).map { j in Double(abs(i - j)) } }
    private var squared: [[Double]] { line.map { $0.map { $0 * $0 } } }

    // MARK: - Agreement with vegan's results

    @Test(arguments: ["pearson_n12", "spearman_n12", "pearson_n25"])
    func matchesVeganPermutationByPermutation(_ name: String) throws {
        let fixture = try #require(try loadFixtures()[name])
        let method = try #require(CorrelationMethod(rawValue: fixture.method))
        let analysis = try #require(MantelAnalysis(response: fixture.response, predictor: fixture.predictor,
                                                   method: method))
        let outcome = try #require(analysis.run(options: AnalysisOptions(iterations: fixture.permutations,
                                                                         seed: UInt64(fixture.seed))))
        #expect(abs(outcome.r - fixture.statistic) < 1e-12)
        #expect(outcome.pairCount == fixture.n * (fixture.n - 1) / 2)
        let values = try #require(outcome.distribution?.values)
        #expect(values.count == fixture.perm.count)
        #expect(zip(values, fixture.perm).allSatisfy { abs($0 - $1) < 1e-12 })
        #expect(outcome.pValue == fixture.signif)
    }

    // MARK: - Pairs

    @Test func nonFiniteResponsePairsAreLeftOut() throws {
        var response = squared
        response[0][4] = .infinity
        response[4][0] = .infinity
        let analysis = try #require(MantelAnalysis(response: response, predictor: line))
        let outcome = try #require(analysis.run(options: AnalysisOptions(iterations: 0)))

        var x: [Double] = [], y: [Double] = []
        for j in 0..<5 { for i in 0..<j where !(i == 0 && j == 4) { x.append(line[i][j]); y.append(squared[i][j]) } }
        #expect(outcome.pairCount == 9)
        #expect(abs(outcome.r - pearsonCorrelation(x, y)) < 1e-12)
        #expect(outcome.distribution == nil)
    }

    @Test func spearmanIsOneForAMonotoneRelation() throws {
        let analysis = try #require(MantelAnalysis(response: squared, predictor: line, method: .spearman))
        let outcome = try #require(analysis.run(options: AnalysisOptions(iterations: 0)))
        #expect(abs(outcome.r - 1) < 1e-12)
    }

    @Test func sameSeedGivesTheSameNullDistribution() throws {
        let analysis = try #require(MantelAnalysis(response: squared, predictor: line))
        let first = analysis.run(options: AnalysisOptions(iterations: 50, seed: 11))?.distribution
        let second = analysis.run(options: AnalysisOptions(iterations: 50, seed: 11))?.distribution
        #expect(first == second)
        #expect(first?.analysisType == AnalysisType.mantel.tag)
    }

    // MARK: - Named matrices

    @Test func namedMatricesAreMatchedByName() throws {
        let names = ["a", "b", "c", "d", "e"]
        var response = DistanceMatrix<TestMeasure>(groupNames: names)
        var predictor = DistanceMatrix<TestMeasure>(groupNames: names.reversed())
        for i in 0..<5 {
            for j in (i + 1)..<5 {
                response[i, j] = squared[i][j]
                predictor[4 - i, 4 - j] = line[i][j]
            }
        }
        let named = try #require(MantelAnalysis(response: response, predictor: predictor))
        let plain = try #require(MantelAnalysis(response: squared, predictor: line))
        let options = AnalysisOptions(iterations: 20, seed: 3)
        #expect(named.run(options: options)?.distribution == plain.run(options: options)?.distribution)
    }

    @Test func differentNamesGiveNil() {
        let response = DistanceMatrix<TestMeasure>(groupNames: ["a", "b", "c", "d"])
        let predictor = DistanceMatrix<TestMeasure>(groupNames: ["a", "b", "c", "x"])
        #expect(MantelAnalysis(response: response, predictor: predictor) == nil)
    }

    // MARK: - Error rate

    /// Distances of independent random points: P ≤ 0.05 should happen one time in twenty.
    @Test(arguments: CorrelationMethod.allCases)
    func falsePositiveRateIsNominal(_ method: CorrelationMethod) throws {
        var rng = RMersenneTwister(seed: 20261231)
        func distances() -> [[Double]] {
            let points = (0..<12).map { _ in (rng.unifRand(), rng.unifRand()) }
            return points.map { a in points.map { b in hypot(a.0 - b.0, a.1 - b.1) } }
        }
        let trials = 600
        var rejected = 0
        for trial in 0..<trials {
            var response = distances()
            // Some pairs missing, always in the same place.
            for (i, j) in [(0, 1), (2, 5), (7, 9)] { response[i][j] = .infinity; response[j][i] = .infinity }
            let analysis = try #require(MantelAnalysis(response: response, predictor: distances(), method: method))
            let outcome = try #require(analysis.run(options: AnalysisOptions(iterations: 99, seed: UInt64(trial))))
            if try #require(outcome.pValue) <= 0.05 { rejected += 1 }
        }
        // Four standard errors either side of 0.05.
        #expect(abs(Double(rejected) / Double(trials) - 0.05) < 0.036)
    }

    /// Relabelling the ends of a line leaves its distances as they were, so 2 of the 120 orders tie with the observed.
    @Test func permutationsThatChangeNothingAreTies() throws {
        let outcome = try #require(MantelAnalysis(response: line, predictor: line)?
            .run(options: AnalysisOptions(iterations: 4000, seed: 5)))
        #expect(abs(try #require(outcome.pValue) - 2.0 / 120) < 0.009)
    }

    @Test func constantMatricesHaveNoCorrelation() throws {
        let constant = (0..<5).map { i in (0..<5).map { $0 == i ? 0.0 : 0.3 } }
        #expect(MantelAnalysis(response: line, predictor: constant)?.run(options: AnalysisOptions()) == nil)
        #expect(MantelAnalysis(response: constant, predictor: line)?.run(options: AnalysisOptions()) == nil)
    }

    // MARK: - Unusable input

    /// A missing predictor could be moved onto any pair, even if its own pair isn't used.
    @Test func thePredictorMustBeCompleteAndBothSymmetric() {
        var response = squared, predictor = line
        response[1][2] = .infinity; response[2][1] = .infinity
        predictor[1][2] = .nan; predictor[2][1] = .nan
        #expect(MantelAnalysis(response: response, predictor: predictor) == nil)
        predictor = line
        predictor[1][2] = 4
        #expect(MantelAnalysis(response: squared, predictor: predictor) == nil)
    }

    @Test func unusableMatricesGiveNil() {
        var badPredictor = line
        badPredictor[1][2] = .nan
        #expect(MantelAnalysis(response: squared, predictor: badPredictor) == nil)
        #expect(MantelAnalysis(response: squared, predictor: Array(line.prefix(4))) == nil)
        #expect(MantelAnalysis(response: [[0, 1], [1, 0]], predictor: [[0, 1], [1, 0]]) == nil)
        #expect(MantelAnalysis(response: [[0, 1, 2], [1, 0], [2, 1, 0]],
                               predictor: [[0, 1, 2], [1, 0, 1], [2, 1, 0]]) == nil)
    }
}
