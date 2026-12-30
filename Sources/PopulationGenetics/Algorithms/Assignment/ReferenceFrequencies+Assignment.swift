//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ReferenceFrequencies+Assignment.swift
//  PopulationGenetics
//
//  The probability of one multilocus genotype in each reference stratum (Paetkau et al. 1995), a port of
//  gstudio's multilocus_assignment().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension ReferenceFrequencies {

    /// The probability of a genotype in each stratum, and the posterior probability that it came from each, with
    /// every stratum equally likely beforehand (Paetkau et al. 1995).
    ///
    /// The posterior is computed from log-likelihoods, so it stays accurate with many loci even when the probability
    /// itself is too small to represent.
    ///
    /// - Parameters:
    ///   - profile: The genotype. Loci it lacks are skipped for every stratum, so results for individuals genotyped
    ///     at different loci can't be compared.
    ///   - model: How genotype probabilities are computed. gstudio's default, which excludes a stratum lacking one of
    ///     the alleles, is a minimum frequency of 0.
    /// - Returns: One entry per stratum, most probable first, strata with probability 0 included; `nil` if the
    ///   profile is empty or has a locus the reference lacks.
    public func assignment(of profile: GenotypeProfile, model: GenotypeProbability) -> [StratumLikelihood]? {
        guard !profile.entries.isEmpty else { return nil }
        var logLikelihoods = [Double](repeating: 0, count: strata.count)
        for entry in profile.entries {
            guard let p = frequencies(of: entry.first, atLocus: entry.locus),
                  let q = frequencies(of: entry.second, atLocus: entry.locus) else { return nil }
            for k in strata.indices {
                logLikelihoods[k] += model.logLikelihood(p[k], q[k], isHomozygote: entry.isHomozygote)
            }
        }
        let posterior = GenotypeProbability.posterior(logLikelihoods)
        return strata.indices
            .map { StratumLikelihood(stratum: strata[$0], logLikelihood: logLikelihoods[$0],
                                     posterior: posterior?[$0] ?? .nan) }
            .enumerated()
            .sorted { ($1.element.logLikelihood, $0.offset) < ($0.element.logLikelihood, $1.offset) }
            .map(\.element)
    }
}
