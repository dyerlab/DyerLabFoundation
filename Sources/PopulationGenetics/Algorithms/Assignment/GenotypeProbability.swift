//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeProbability.swift
//  PopulationGenetics
//
//  The probability of a diploid genotype given its alleles' frequencies and an inbreeding coefficient, and
//  the posterior over strata from log-likelihoods (gstudio's .locus_loglik() and .posterior()).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// How genotype probabilities are computed from allele frequencies.
public struct GenotypeProbability: Sendable, Hashable {

    /// The inbreeding coefficient, F, from 0 to 1.
    public let inbreeding: Double

    /// The frequency given to an allele that the reference lacks. Alleles missing from a sample are often present at
    /// low frequency in its population; with 0, such an allele makes the genotype impossible there.
    public let minimumFrequency: Double

    /// Creates the settings.
    ///
    /// - Parameters:
    ///   - inbreeding: The inbreeding coefficient (default 0, Hardy–Weinberg proportions).
    ///   - minimumFrequency: The frequency given to an allele that the reference lacks (default 0.01).
    /// - Returns: `nil` if `inbreeding` is outside 0–1 or `minimumFrequency` outside 0–1 (1 excluded).
    public init?(inbreeding: Double = 0, minimumFrequency: Double = 0.01) {
        guard (0...1).contains(inbreeding), (0..<1).contains(minimumFrequency) else { return nil }
        self.inbreeding = inbreeding
        self.minimumFrequency = minimumFrequency
    }

    /// The log-probability of a genotype: p²(1 − F) + pF for a homozygote, 2pq(1 − F) for a heterozygote.
    ///
    /// - Parameters:
    ///   - p: The first allele's frequency.
    ///   - q: The second allele's frequency.
    ///   - isHomozygote: Whether the two alleles are the same.
    /// - Returns: The natural logarithm; `-.infinity` for an impossible genotype.
    public func logLikelihood(_ p: Double, _ q: Double, isHomozygote: Bool) -> Double {
        let p = p > 0 ? p : minimumFrequency
        let q = q > 0 ? q : minimumFrequency
        return isHomozygote ? log(p * p * (1 - inbreeding) + p * inbreeding) : log(2 * p * q * (1 - inbreeding))
    }

    /// Posterior probabilities with equal priors, from log-likelihoods.
    ///
    /// - Parameter logLikelihoods: One log-likelihood per candidate.
    /// - Returns: Probabilities that sum to 1, or `nil` if every candidate is impossible.
    static func posterior(_ logLikelihoods: [Double]) -> [Double]? {
        guard let largest = logLikelihoods.max(), largest > -.infinity else { return nil }
        let weights = logLikelihoods.map { exp($0 - largest) }
        let total = weights.reduce(0, +)
        return weights.map { $0 / total }
    }
}
