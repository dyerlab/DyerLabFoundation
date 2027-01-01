//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RandomVariateTests.swift
//  MatrixTests
//
//  RMersenneTwister's variates against R's rexp(), rnorm(), rbinom(), rmultinom() and sample.int(prob =)
//  for the same seeds (Fixtures/generate_random_fixtures.R), and the gamma variates against their moments.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix

struct RandomVariateTests {

    struct Binomial: Decodable { let size: Int; let p: Double; let draws: [Int] }
    struct Weighted: Decodable { let p: [Double]; let draws: [Int] }
    struct Fixtures: Decodable {
        let seed: Int
        let exponential: [Double]
        let normal: [Double]
        let binomial: [Binomial]
        let multinomial: [Weighted]
        let sample: [Weighted]
    }

    private func fixtures() throws -> Fixtures {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/random_fixtures.json")
        return try JSONDecoder().decode(Fixtures.self, from: Data(contentsOf: url))
    }

    @Test func continuousDrawsMatchR() throws {
        let f = try fixtures()
        var rng = RMersenneTwister(seed: f.seed)
        for value in f.exponential { #expect(abs(rng.exponential() - value) < 1e-13) }
        rng = RMersenneTwister(seed: f.seed)
        for value in f.normal { #expect(abs(rng.normal() - value) < 1e-12) }
    }

    @Test func binomialDrawsMatchR() throws {
        let f = try fixtures()
        for set in f.binomial {
            var rng = RMersenneTwister(seed: f.seed)
            #expect(set.draws.map { _ in rng.binomial(size: set.size, probability: set.p) } == set.draws,
                    "n = \(set.size), p = \(set.p)")
        }
    }

    @Test func weightedDrawsMatchR() throws {
        let f = try fixtures()
        for set in f.multinomial {
            var rng = RMersenneTwister(seed: f.seed)
            #expect(rng.multinomial(size: set.draws.reduce(0, +), probabilities: set.p) == set.draws)
        }
        for set in f.sample {
            var rng = RMersenneTwister(seed: f.seed)
            #expect(rng.sampleIndices(size: set.draws.count, probabilities: set.p) == set.draws)
        }
    }

    @Test(arguments: [0.05, 0.7, 1, 4.5, 60])
    func gammaHasItsMoments(shape: Double) {
        var rng = RMersenneTwister(seed: 11)
        let n = 40_000
        let draws = (0..<n).map { _ in rng.gamma(shape: shape) }
        let mean = draws.reduce(0, +) / Double(n)
        let variance = draws.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(n - 1)
        // Mean and variance are both the shape; their standard errors are √(k/n) and √((2k² + 6k)/n).
        #expect(abs(mean - shape) < 4.5 * sqrt(shape / Double(n)))
        #expect(abs(variance - shape) < 4.5 * sqrt((2 * shape * shape + 6 * shape) / Double(n)))
        #expect(draws.allSatisfy { $0 >= 0 })
    }
}
