//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  WrightFisherSimulation.swift
//  PopulationGenetics
//
//  Allele frequencies among strata after migration and drift, and Hardy-Weinberg samples from them: ports
//  of gstudio's wf_frequencies() and wf_genotypes(), matched draw for draw. Fixture:
//  Tests/PopulationGeneticsTests/Fixtures/generate_wright_fisher_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Allele frequencies among strata that have evolved by migration and drift.
///
/// Simulating frequencies is far faster than simulating individuals, and enough when mating is random and loci are
/// independent. Use ``GenotypePool`` for mutation, selfing or other mating rules.
///
/// ```swift
/// var rng = RMersenneTwister(seed: 1)
/// let start = [SimulatedLocus(name: "L1", alleles: ["A", "B"], frequencies: [[0.5, 0.5]])]
/// if let simulated = WrightFisherSimulation(initial: start, migration: m, effectiveSizes: [100], generations: 200,
///                                           using: &rng) {
///     let sample = simulated.genotypes(sizes: [30], using: &rng)
/// }
/// ```
public struct WrightFisherSimulation: Sendable, Hashable {

    /// The strata, in the order of the migration matrix.
    public let strata: [String]

    /// Every locus's frequencies, by stratum.
    public let loci: [SimulatedLocus]

    /// Evolves allele frequencies from a common start.
    ///
    /// - Parameters:
    ///   - initial: The loci, each with a single row of frequencies that every stratum starts with (rescaled to sum
    ///     to 1).
    ///   - migration: A square matrix whose rows sum to 1: the share of each stratum's genes (row) drawn from every
    ///     stratum (column). Its row names are the strata, or `Pop01`, `Pop02`, ... if it has none.
    ///   - effectiveSizes: Each stratum's effective size, rounded to whole individuals, or one for all.
    ///   - generations: The generations to run.
    ///   - rng: The generator.
    /// - Returns: `nil` if there are fewer than two strata, the matrix isn't row-stochastic, a size isn't positive, or
    ///   a locus has unusable frequencies.
    public init?(initial: [SimulatedLocus], migration: Matrix, effectiveSizes: [Double], generations: Int,
                 using rng: inout RMersenneTwister) {
        let K = migration.rows
        guard K > 1, migration.cols == K, generations >= 0, !initial.isEmpty,
              effectiveSizes.count == 1 || effectiveSizes.count == K,
              effectiveSizes.allSatisfy({ $0 > 0 && $0.isFinite }) else { return nil }
        let rows = (0..<K).map { i in (0..<K).map { migration[i, $0] } }
        guard rows.allSatisfy({ row in row.allSatisfy { $0 >= 0 } && abs(row.reduce(0, +) - 1) <= 1e-8 }) else {
            return nil
        }
        let sizes = effectiveSizes.count == 1 ? Array(repeating: effectiveSizes[0], count: K) : effectiveSizes
        let model = WrightFisherModel(strataCount: K, migration: rows.flatMap { $0 },
                                      geneCopies: sizes.map { 2 * max(1, Int($0.rounded(.toNearestOrEven))) },
                                      generations: generations)
        var loci: [SimulatedLocus] = []
        for locus in initial {
            guard let start = locus.frequencies.first, start.count == locus.alleles.count, !start.isEmpty,
                  start.allSatisfy({ $0 >= 0 }), start.reduce(0, +) > 0 else { return nil }
            let total = start.reduce(0, +)
            let p = model.evolve(from: start.map { $0 / total }, using: &rng)
            loci.append(SimulatedLocus(name: locus.name, alleles: locus.alleles, frequencies: (0..<K).map {
                Array(p[$0 * start.count..<($0 + 1) * start.count])
            }))
        }
        let named = migration.rowNames
        strata = Set(named).count == K && !named.contains("") ? named
            : (1...K).map { String(format: "Pop%02d", $0) }
        self.loci = loci
    }

    /// Samples diploid genotypes in Hardy–Weinberg proportions.
    ///
    /// - Parameters:
    ///   - sizes: The individuals to sample from each stratum, or one number for all.
    ///   - rng: The generator.
    /// - Returns: The genotypes, stratum by stratum, and each individual's stratum; `nil` if the sizes don't match the
    ///   strata or one is less than 1, or a locus has more than 255 alleles.
    public func genotypes(sizes: [Int], using rng: inout RMersenneTwister)
        -> (matrix: GenotypeMatrix, strata: [String])? {
        guard sizes.count == 1 || sizes.count == strata.count, sizes.allSatisfy({ $0 > 0 }),
              loci.allSatisfy({ $0.alleles.count < 256 }) else { return nil }
        let sizes = sizes.count == 1 ? Array(repeating: sizes[0], count: strata.count) : sizes
        var columns: [any GenotypeColumn] = []
        for locus in loci {
            var left: [UInt8] = [], right: [UInt8] = []
            for (n, p) in zip(sizes, locus.frequencies) {
                let draws = rng.sampleIndices(size: 2 * n, probabilities: p).map { UInt8($0 + 1) }
                left += draws[..<n]
                right += draws[n...]
            }
            columns.append(MultiallelicColumn(codebook: AlleleCodebook(alleles: locus.alleles), left: left,
                                              right: right))
        }
        let labels = zip(strata, sizes).flatMap { Array(repeating: $0, count: $1) }
        let individuals = zip(strata, sizes).flatMap { stratum, n in
            (1...n).map { Individual(name: "\(stratum)-\($0)") }
        }
        return (GenotypeMatrix(individuals: individuals, loci: loci.map { Locus(name: $0.name) }, columns: columns),
                labels)
    }
}
