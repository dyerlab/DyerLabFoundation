//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  WrightFisherModel.swift
//  PopulationGenetics
//
//  Wright-Fisher evolution of allele frequencies among strata: migration, then multinomial drift of 2Ne
//  gene copies per stratum each generation (gstudio's .pgn_wf(), matched draw for draw).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Migration and drift among strata, as numbers only.
struct WrightFisherModel: Sendable {

    /// The number of strata.
    let strataCount: Int

    /// The row-stochastic migration matrix, row by row: the share of each stratum's genes drawn from every other.
    let migration: [Double]

    /// The gene copies that survive each generation in each stratum, 2Ne.
    let geneCopies: [Int]

    /// The generations to run.
    let generations: Int

    /// Evolves one locus from the same frequencies in every stratum.
    ///
    /// - Parameters:
    ///   - initial: The starting allele frequencies, summing to 1.
    ///   - rng: The generator.
    /// - Returns: Frequencies row by row, stratum by allele.
    func evolve(from initial: [Double], using rng: inout RMersenneTwister) -> [Double] {
        let K = strataCount, A = initial.count
        var p = (0..<K).flatMap { _ in initial }
        var mixed = p
        var left = geneCopies
        var rest = [Double](repeating: 1, count: K)
        // Only the strata that send genes, since supplied matrices are often sparse. Fused multiply-add rounds as R's
        // matrix product does; whether a fixed allele uses up a random draw depends on that last bit.
        let sources = (0..<K).map { i in
            (0..<K).filter { migration[i * K + $0] != 0 }.map { ($0, migration[i * K + $0]) }
        }
        for _ in 0..<generations {
            for i in 0..<K {
                for a in 0..<A { mixed[i * A + a] = 0 }
                for (j, m) in sources[i] {
                    for a in 0..<A { mixed[i * A + a].addProduct(m, p[j * A + a]) }
                }
                left[i] = geneCopies[i]
                rest[i] = 1
            }
            for a in 0..<(A - 1) {
                for i in 0..<K {
                    let q = mixed[i * A + a]
                    let count = rng.binomial(size: left[i],
                                             probability: rest[i] > 1e-12 ? min(1, max(0, q / rest[i])) : 0)
                    p[i * A + a] = Double(count) / Double(geneCopies[i])
                    left[i] -= count
                    rest[i] -= q
                }
            }
            for i in 0..<K { p[i * A + A - 1] = Double(left[i]) / Double(geneCopies[i]) }
        }
        return p
    }
}
