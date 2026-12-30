//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StratumLikelihood.swift
//  PopulationGenetics
//
//  How well one stratum explains a genotype: a row of gstudio's multilocus_assignment().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The probability of a genotype in one stratum.
public struct StratumLikelihood: Sendable, Hashable, Identifiable {

    /// The stratum's name.
    public let stratum: String

    /// The natural logarithm of ``probability``; `-.infinity` for a stratum that can't produce the genotype.
    public let logLikelihood: Double

    /// The probability that the individual came from this stratum, given that it came from one of them, each equally
    /// likely beforehand; `.nan` if no stratum can produce the genotype.
    public let posterior: Double

    /// The multilocus genotype's probability, which can be too small to represent with many loci.
    public var probability: Double { exp(logLikelihood) }

    /// The stratum's name.
    public var id: String { stratum }

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - stratum: The stratum's name.
    ///   - logLikelihood: The log-probability of the genotype there.
    ///   - posterior: The posterior probability of the stratum.
    public init(stratum: String, logLikelihood: Double, posterior: Double) {
        self.stratum = stratum
        self.logLikelihood = logLikelihood
        self.posterior = posterior
    }
}
