//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureCopies+Maximization.swift
//  PopulationGenetics
//
//  Expectation-maximization for the admixture model, from one starting point (Tang et al. 2005).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension AdmixtureCopies {

    /// Where one run of the algorithm stopped.
    struct Maximum: Sendable {
        /// The estimates there.
        let parameters: Parameters
        /// The log likelihood there.
        let logLikelihood: Double
        /// The iterations it took.
        let iterations: Int
        /// Whether it stopped because the likelihood had stopped rising, and not for lack of iterations.
        let converged: Bool
    }

    /// Climbs to a local maximum of the likelihood.
    ///
    /// Each iteration splits every allele copy among the clusters in proportion to q p, then re-estimates q and p from
    /// the expected counts.
    ///
    /// - Parameters:
    ///   - start: The starting point.
    ///   - clusters: The number of clusters.
    ///   - maximumIterations: The most iterations.
    ///   - tolerance: The change in log-likelihood that counts as converged.
    ///   - cancellation: Stops it early, unconverged, when its task is cancelled.
    /// - Returns: The maximum.
    func maximize(from start: Parameters, clusters K: Int, maximumIterations: Int, tolerance: Double,
                  cancellation: TaskCancellation) -> Maximum {
        let width = alleles.count
        var current = start
        var last = -Double.infinity
        for iteration in 1...maximumIterations {
            if cancellation.isCancelled { break }
            var ancestry = [Double](repeating: 0, count: current.ancestry.count)
            // The small constant keeps a frequency from reaching 0, from which it couldn't return.
            var frequencies = [Double](repeating: 1e-12, count: current.frequencies.count)
            for cell in cells {
                let row = cell.individual * K
                var chance = 0.0
                for k in 0..<K { chance += current.ancestry[row + k] * current.frequencies[k * width + cell.allele] }
                let weight = cell.copies / chance
                for k in 0..<K {
                    let share = weight * current.ancestry[row + k] * current.frequencies[k * width + cell.allele]
                    ancestry[row + k] += share
                    frequencies[k * width + cell.allele] += share
                }
            }
            for i in 0..<individualCount {
                let copies = max(copiesPerIndividual[i], 1)
                for k in 0..<K { ancestry[i * K + k] /= copies }
            }
            normalize(&frequencies, clusters: K)
            current = Parameters(ancestry: ancestry, frequencies: frequencies)
            let logLikelihood = logLikelihood(current, clusters: K)
            if abs(logLikelihood - last) < tolerance {
                return Maximum(parameters: current, logLikelihood: logLikelihood, iterations: iteration,
                               converged: true)
            }
            last = logLikelihood
        }
        return Maximum(parameters: current, logLikelihood: last, iterations: maximumIterations, converged: false)
    }
}
