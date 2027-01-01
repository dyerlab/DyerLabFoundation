//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullDesign.swift
//  PopulationGenetics
//
//  The sampling design a symmetric null reproduces - strata, individuals, loci, alleles and missing
//  genotypes - and the simulation of data sets that share it (gstudio's .pgn_design(), .pgn_balance(),
//  .pgn_sample_freqs() and .pgn_genotypes(), matched draw for draw).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// What simulated data sets share with the observed one.
struct SymmetricNullDesign: Sendable {

    /// One locus: its alleles in label order, their pooled frequencies and who is genotyped.
    struct Locus: Sendable {
        /// The locus's name.
        let name: String
        /// The frequency of each allele over all the strata.
        let pooled: [Double]
        /// The observed frequencies, by stratum.
        let observed: LocusStratumFrequencies
        /// Whether each individual is missing, in stratum order.
        let isMissing: [Bool]
    }

    /// A simulated data set, ready for a population graph.
    struct Sample: Sendable {
        /// The number of variables for each individual.
        let variables: Int
        /// The variables, row by row: a row for each individual.
        let values: [Double]
        /// The simulated frequencies at each locus, by stratum.
        let frequencies: [LocusStratumFrequencies]
    }

    /// The strata, in name order.
    let strata: [String]

    /// The individuals sampled from each stratum.
    let sizes: [Int]

    /// Loci with more than one allele.
    let loci: [Locus]

    /// Each individual's stratum, in stratum order.
    var groups: [String] { zip(strata, sizes).flatMap { Array(repeating: $0, count: $1) } }

    /// The observed Gst and mean Hs.
    var observedDifferentiation: (gst: Double, hs: Double) {
        LocusStratumFrequencies.differentiation(loci.map(\.observed))
    }

    /// The observed Hs of each stratum.
    var observedDiversity: [Double] { LocusStratumFrequencies.meanDiversity(loci.map(\.observed)) }

    /// Reads the design from genotypes.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes. One missing either allele counts as missing.
    ///   - labels: Each individual's stratum.
    /// - Returns: `nil` with fewer than four strata or no variable locus, or if the strata don't match.
    init?(matrix: GenotypeMatrix, strata labels: [String]) {
        guard labels.count == matrix.individualCount else { return nil }
        let members = Dictionary(grouping: labels.indices) { labels[$0] }
        let strata = members.keys.sorted()
        guard strata.count >= 4 else { return nil }
        let rows = strata.map { members[$0] ?? [] }
        loci = zip(matrix.loci, matrix.columns).compactMap { locus, column in
            let genotypes = rows.map { $0.map { row -> (UInt8, UInt8)? in
                guard let pair = column.alleles(at: row), pair.0 != 0, pair.1 != 0 else { return nil }
                return pair
            } }
            var totals = [Double](repeating: 0, count: column.codebook.count)
            let tallies = genotypes.map { group -> [Double] in
                var tally = [Double](repeating: 0, count: totals.count)
                for case let (a, b)? in group {
                    tally[Int(a)] += 1
                    tally[Int(b)] += 1
                }
                for i in tally.indices { totals[i] += tally[i] }
                return tally
            }
            let alleles = column.codebook.alleleIndices.filter { totals[Int($0)] > 0 }
                .sorted { column.codebook.label(for: $0) < column.codebook.label(for: $1) }.map(Int.init)
            guard alleles.count > 1 else { return nil }
            // Rescaled after dividing, as gstudio does, so that they agree to the last bit.
            let copies = totals.reduce(0, +)
            let shares = alleles.map { totals[$0] / copies }
            let sum = shares.reduce(0, +)
            let sizes = genotypes.map { $0.count { $0 != nil } }
            let frequencies = zip(tallies, sizes).map { tally, n in
                n == 0 ? [] : alleles.map { tally[$0] / Double(2 * n) }
            }
            return Locus(name: locus.name, pooled: shares.map { $0 / sum },
                         observed: LocusStratumFrequencies(frequencies: frequencies, sizes: sizes),
                         isMissing: genotypes.flatMap { $0.map { $0 == nil } })
        }
        guard !loci.isEmpty else { return nil }
        self.strata = strata
        sizes = rows.map(\.count)
    }

    // MARK: - Migration

    /// A symmetric, doubly stochastic migration kernel: exp(−d/s) with zero diagonal, balanced so that every stratum
    /// sends and receives the same share however unevenly the strata are spaced.
    ///
    /// - Parameter distances: Distances among the strata, in stratum order.
    /// - Returns: The kernel row by row, and its scale s, the largest nearest-neighbour distance; `nil` if no two
    ///   strata are apart.
    static func kernel(distances: [[Double]]) -> (values: [Double], scale: Double)? {
        let K = distances.count
        let nearest = distances.indices.map { i in
            distances.indices.filter { $0 != i }.map { distances[i][$0] }.min() ?? .infinity
        }
        guard let scale = nearest.filter({ $0.isFinite && $0 > 0 }).max() else { return nil }
        let k = distances.indices.flatMap { i in
            distances.indices.map { i == $0 ? 0 : exp(-distances[i][$0] / scale) }
        }
        var d = [Double](repeating: 1, count: K)
        for _ in 0..<10_000 {
            let next = (0..<K).map { i in
                sqrt(d[i] / (0..<K).reduce(0.0) { $0.addingProduct(k[i * K + $1], d[$1]) })
            }
            let change = zip(next, d).map { abs($0 - $1) }.max() ?? 0
            d = next
            if change < 1e-10 { break }
        }
        var balanced = (0..<K).flatMap { i in (0..<K).map { k[i * K + $0] * (d[i] * d[$0]) } }
        for i in 0..<K {
            let total = balanced[i * K..<(i + 1) * K].reduce(0, +)
            for j in 0..<K { balanced[i * K + j] /= total }
        }
        return (balanced, scale)
    }

    /// The migration matrix that sends a share of every stratum's genes through a kernel.
    ///
    /// - Parameters:
    ///   - kernel: The balanced kernel, row by row.
    ///   - rate: The share of migrants, m.
    /// - Returns: (1 − m)I + mB, row by row.
    func migration(through kernel: [Double], rate: Double) -> [Double] {
        var matrix = kernel.map { rate * $0 }
        for i in strata.indices { matrix[i * strata.count + i] = 1 - rate }
        return matrix
    }

    /// Finds the migration rate at which simulated samples are as differentiated as the target, by bisection.
    ///
    /// - Parameters:
    ///   - target: The Gst to match.
    ///   - kernel: The balanced kernel.
    ///   - geneCopies: 2Ne of each stratum.
    ///   - generations: The generations simulated.
    ///   - replicates: Samples simulated per step.
    ///   - rng: The generator.
    /// - Returns: The rate.
    func tunedRate(target: Double, kernel: [Double], geneCopies: [Int], generations: Int, replicates: Int,
                   using rng: inout RMersenneTwister) -> Double {
        var low = log(1e-4), high = log(0.95)
        for _ in 0..<12 {
            let middle = (low + high) / 2
            let model = WrightFisherModel(strataCount: strata.count,
                                          migration: migration(through: kernel, rate: exp(middle)),
                                          geneCopies: geneCopies, generations: generations)
            // A sample in which every locus is fixed has no Gst; a step of only those counts as above the target.
            let gst = (0..<replicates).map { _ in
                LocusStratumFrequencies.differentiation(sampleFrequencies(model, using: &rng)).gst
            }.finiteMean
            if gst.isNaN || gst > target { low = middle } else { high = middle }
        }
        return exp((low + high) / 2)
    }

    // MARK: - Simulating

    /// Simulates allele frequencies in samples with the observed numbers genotyped.
    ///
    /// - Parameters:
    ///   - model: The migration and drift.
    ///   - rng: The generator.
    /// - Returns: One entry per locus.
    func sampleFrequencies(_ model: WrightFisherModel, using rng: inout RMersenneTwister)
        -> [LocusStratumFrequencies] {
        let evolved = loci.map { model.evolve(from: $0.pooled, using: &rng) }
        return zip(loci, evolved).map { locus, p in
            let A = locus.pooled.count
            let frequencies = locus.observed.sizes.enumerated().map { k, n -> [Double] in
                guard n > 0 else { return [] }
                var counts = [Double](repeating: 0, count: A)
                for allele in rng.sampleIndices(size: 2 * n, probabilities: Array(p[k * A..<(k + 1) * A])) {
                    counts[allele] += 1
                }
                return counts.map { $0 / Double(2 * n) }
            }
            return LocusStratumFrequencies(frequencies: frequencies, sizes: locus.observed.sizes)
        }
    }

    /// Simulates a data set of Hardy–Weinberg genotypes, missing where the observed ones are.
    ///
    /// - Parameters:
    ///   - model: The migration and drift.
    ///   - rng: The generator.
    /// - Returns: The multivariate genotypes, individual by allele over all loci, and their frequencies.
    func sample(_ model: WrightFisherModel, using rng: inout RMersenneTwister) -> Sample {
        let evolved = loci.map { model.evolve(from: $0.pooled, using: &rng) }
        let N = sizes.reduce(0, +), width = loci.reduce(0) { $0 + $1.pooled.count }
        var values = [Double](repeating: 0, count: N * width)
        var frequencies: [LocusStratumFrequencies] = []
        var offset = 0
        for (locus, p) in zip(loci, evolved) {
            let A = locus.pooled.count
            var start = 0
            var perStratum: [[Double]] = []
            for (k, n) in sizes.enumerated() {
                let draws = rng.sampleIndices(size: 2 * n, probabilities: Array(p[k * A..<(k + 1) * A]))
                var counts = [Double](repeating: 0, count: A)
                for i in 0..<n where !locus.isMissing[start + i] {
                    for allele in [draws[i], draws[n + i]] {
                        values[(start + i) * width + offset + allele] += 0.5
                        counts[allele] += 1
                    }
                }
                let typed = locus.observed.sizes[k]
                perStratum.append(typed == 0 ? [] : counts.map { $0 / Double(2 * typed) })
                start += n
            }
            frequencies.append(LocusStratumFrequencies(frequencies: perStratum, sizes: locus.observed.sizes))
            offset += A
        }
        return Sample(variables: width, values: values, frequencies: frequencies)
    }
}
