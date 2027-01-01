//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureCopies+Gibbs.swift
//  PopulationGenetics
//
//  The Gibbs sampler of Pritchard et al. (2000) for the admixture model with unlinked loci and independent
//  allele frequencies. It follows gstudio's order of draws, but its gamma variates aren't R's, so the two
//  agree in distribution rather than draw for draw.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

extension AdmixtureCopies {

    /// Posterior summaries of the sampler's kept iterations.
    struct Posterior: Sendable {
        /// The mean ancestry proportions and allele frequencies.
        let mean: Parameters
        /// The standard deviation of each ancestry proportion, individual by cluster.
        let deviation: [Double]
        /// The mean Dirichlet parameter of the ancestry proportions; `.nan` for one cluster.
        let alpha: Double
        /// The estimated log probability of the data for this number of clusters: the mean log likelihood less half its
        /// variance.
        let logEvidence: Double
        /// The log likelihood at every iteration, including those discarded.
        let trace: [Double]
    }

    /// Runs the sampler.
    ///
    /// - Parameters:
    ///   - clusters: The number of clusters.
    ///   - burnIn: Iterations discarded first.
    ///   - iterations: Iterations kept.
    ///   - alpha: The Dirichlet parameter of the ancestry proportions, or its starting value.
    ///   - lambda: The Dirichlet parameter of the allele frequencies.
    ///   - updatesAlpha: Whether alpha is estimated.
    ///   - rng: The generator.
    /// - Returns: The posterior, or `nil` if the task was cancelled.
    func sample(clusters K: Int, burnIn: Int, iterations: Int, alpha: Double, lambda: Double, updatesAlpha: Bool,
                using rng: inout RMersenneTwister) -> Posterior? {
        let width = alleles.count
        var alpha = alpha
        var current = randomStart(clusters: K, using: &rng)
        var sum = Parameters(ancestry: current.ancestry.map { _ in 0 }, frequencies: current.frequencies.map { _ in 0 })
        var squares = sum.ancestry
        var alphaSum = 0.0
        var trace: [Double] = []
        var chances = [Double](repeating: 0, count: K)
        let typed = copiesPerIndividual.indices.filter { copiesPerIndividual[$0] > 0 }

        for iteration in 0..<(burnIn + iterations) {
            if Task.isCancelled { return nil }
            // Assign every copy to a cluster with probability proportional to q p.
            var byIndividual = [Double](repeating: 0, count: individualCount * K)
            var byAllele = [Double](repeating: 0, count: K * width)
            for cell in cells {
                var total = 0.0
                for k in 0..<K {
                    total += current.ancestry[cell.individual * K + k] * current.frequencies[k * width + cell.allele]
                    chances[k] = total
                }
                for _ in 0..<Int(cell.copies) {
                    let u = rng.unifRand() * total
                    var k = 0
                    while k < K - 1, u > chances[k] { k += 1 }
                    byIndividual[cell.individual * K + k] += 1
                    byAllele[k * width + cell.allele] += 1
                }
            }

            // Draw the proportions and frequencies from their Dirichlet full conditionals.
            for i in 0..<individualCount {
                let row = i * K..<(i + 1) * K
                for index in row { current.ancestry[index] = positiveGamma(byIndividual[index] + alpha, using: &rng) }
                let total = current.ancestry[row].reduce(0, +)
                for index in row {
                    current.ancestry[index] = copiesPerIndividual[i] > 0 ? current.ancestry[index] / total
                        : 1 / Double(K)
                }
            }
            for index in byAllele.indices {
                current.frequencies[index] = positiveGamma(byAllele[index] + lambda, using: &rng)
            }
            normalize(&current.frequencies, clusters: K)

            if updatesAlpha, K > 1 {
                let proposal = alpha + rng.normal(standardDeviation: 0.025)
                if proposal > 0, proposal < 10 {
                    let logs = typed.reduce(0.0) { sum, i in
                        (0..<K).reduce(sum) { $0 + log(current.ancestry[i * K + $1]) }
                    }
                    func logDensity(_ a: Double) -> Double {
                        Double(typed.count) * (lgamma(Double(K) * a) - Double(K) * lgamma(a)) + (a - 1) * logs
                    }
                    if log(rng.unifRand()) < logDensity(proposal) - logDensity(alpha) { alpha = proposal }
                }
            }

            trace.append(logLikelihood(current, clusters: K))
            if iteration >= burnIn {
                for index in current.ancestry.indices {
                    sum.ancestry[index] += current.ancestry[index]
                    squares[index] += current.ancestry[index] * current.ancestry[index]
                }
                for index in current.frequencies.indices { sum.frequencies[index] += current.frequencies[index] }
                alphaSum += alpha
            }
        }

        let kept = Double(iterations)
        let mean = Parameters(ancestry: sum.ancestry.map { $0 / kept }, frequencies: sum.frequencies.map { $0 / kept })
        let deviation = squares.indices.map { index in
            sqrt(max(squares[index] / kept - mean.ancestry[index] * mean.ancestry[index], 0))
        }
        let tail = Vector(trace.suffix(iterations))
        let average = tail.reduce(0, +) / kept
        return Posterior(mean: mean, deviation: deviation, alpha: K > 1 ? alphaSum / kept : .nan,
                         logEvidence: average - tail.variance / 2, trace: trace)
    }

    /// A gamma variate kept above 0, so its logarithm and ratios stay finite.
    ///
    /// - Parameters:
    ///   - shape: The shape.
    ///   - rng: The generator.
    /// - Returns: The variate.
    private func positiveGamma(_ shape: Double, using rng: inout RMersenneTwister) -> Double {
        max(rng.gamma(shape: shape), .leastNormalMagnitude)
    }
}
