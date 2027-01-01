//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IslandModelNull.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Neutral loci simulated under Wright's island model, to compare each locus's Fst with those of like heterozygosity.
///
/// Beaumont and Nichols (1996) simulated genealogies. At equilibrium the model has a simpler form, due to Wright: an
/// allele at frequency p among the migrants has a frequency in each island that follows a beta distribution with
/// parameters p·θ and (1 − p)·θ, where θ = (1 − Fst) / Fst. So a locus is a value of p, a beta variate for each
/// population and a binomial sample from each.
struct IslandModelNull: Sendable {
    /// The loci simulated together, from one generator.
    private static let batch = 2_000
    /// The share of the simulated loci each locus is compared with, those nearest it in heterozygosity.
    private static let share = 0.02
    /// The fewest simulated loci beyond a value that its probability is counted from.
    private static let fewestBeyond = 100

    /// The fewest simulated loci to compare with, whose top tenth is just enough to fit.
    private static let smallestWindow = 500

    /// The simulated loci's heterozygosity, in ascending order.
    private let heterozygosity: [Double]
    /// Their Fst, in the same order.
    private let fst: [Double]

    /// Simulates the loci.
    ///
    /// - Parameters:
    ///   - differentiation: The model's Fst.
    ///   - designs: The gene copies sampled from each population at each of the loci tested. Every simulated locus
    ///     takes one of them at random, so that missing genotypes have the same effect as in the data.
    ///   - count: The loci to simulate.
    ///   - minimum: The least heterozygosity of a locus that is tested.
    ///   - seed: The generator's seed.
    init(differentiation: Double, designs: [[Int]], count: Int, minimum: Double, seed: UInt64) {
        let concentration = (1 - differentiation) / differentiation
        var seeds = SplitMix64(seed: seed)
        let batches = (count + Self.batch - 1) / Self.batch
        let starts = (0..<batches).map { _ in Int(truncatingIfNeeded: seeds.next() >> 1) }
        let simulated = concurrentMap(count: batches) { batch -> [(h: Double, f: Double)] in
            var rng = RMersenneTwister(seed: starts[batch])
            return (0..<Self.batch).compactMap { _ in
                let p = rng.unifRand(),
                    sizes = designs[min(designs.count - 1, Int(rng.unifRand() * Double(designs.count)))]
                let copies = sizes.map { size -> Int in
                    let a = rng.gamma(shape: p * concentration), b = rng.gamma(shape: (1 - p) * concentration)
                    // With very small shapes both round to 0, and the island is fixed for one allele.
                    let local = a + b > 0 ? a / (a + b) : rng.unifRand() < p ? 1 : 0
                    return rng.binomial(size: size, probability: min(1, max(0, local)))
                }
                guard let locus = LocusDifferentiation(copies: copies, sizes: sizes),
                      locus.heterozygosity >= minimum else { return nil }
                return (locus.heterozygosity, locus.fst)
            }
        }.joined().sorted { $0.h < $1.h }
        heterozygosity = simulated.map(\.h)
        fst = simulated.map(\.f)
    }

    /// The probability of an Fst this large, and of one this small, at a neutral locus.
    ///
    /// Few simulated loci reach far into the upper tail, so beyond the last 100 the probability comes from a chi-square
    /// fitted to the top tenth. The lower tail is only counted.
    ///
    /// - Parameter locus: The locus.
    /// - Returns: The two tails, both including the value itself.
    func tails(of locus: LocusDifferentiation) -> (upper: Double, lower: Double) {
        let near = window(at: locus.heterozygosity)
        var above = 0, below = 0
        for value in near {
            if value >= locus.fst - 1e-12 { above += 1 }
            if value <= locus.fst + 1e-12 { below += 1 }
        }
        let count = Double(near.count + 1), lower = Double(below + 1) / count, counted = Double(above + 1) / count
        guard above < Self.fewestBeyond, near.count >= Self.smallestWindow else { return (counted, lower) }
        let limit = empiricalQuantile(Array(near), probability: 0.9)
        guard let tail = TruncatedChiSquare(fitting: near, from: limit) else { return (counted, lower) }
        let beyond = tail.upperTail(limit)
        return (beyond > 0 ? min(0.1, 0.1 * tail.upperTail(locus.fst) / beyond) : counted, lower)
    }

    /// The range that holds most neutral loci of some heterozygosity.
    ///
    /// - Parameters:
    ///   - heterozygosity: The heterozygosity.
    ///   - share: The share of them inside it.
    /// - Returns: The range of Fst.
    func range(at heterozygosity: Double, holding share: Double) -> ClosedRange<Double> {
        let near = Array(window(at: heterozygosity))
        guard !near.isEmpty else { return 0...0 }
        let lower = empiricalQuantile(near, probability: (1 - share) / 2)
        return lower...empiricalQuantile(near, probability: (1 + share) / 2)
    }

    /// The simulated Fst of the loci whose heterozygosity is nearest a value.
    private func window(at value: Double) -> ArraySlice<Double> {
        let size = min(fst.count, max(Int(Self.share * Double(fst.count)), Self.smallestWindow))
        var low = 0, high = heterozygosity.count
        while low < high {
            let middle = (low + high) / 2
            if heterozygosity[middle] < value { low = middle + 1 } else { high = middle }
        }
        let start = min(max(0, low - size / 2), fst.count - size)
        return fst[start..<(start + size)]
    }
}
