//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExcludedIndividual.swift
//  PopulationGenetics
//
//  One individual's exclusion test: a row of gstudio's exclusion_test().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// How probable one individual's genotype is for the stratum it was sampled in.
public struct ExcludedIndividual: Sendable, Hashable, Identifiable {

    /// The individual's row in the genotype matrix.
    public let ordinal: Int

    /// The stratum it was sampled from.
    public let stratum: String

    /// The log-likelihood of its genotype there; `nil` if it couldn't be tested.
    public let logLikelihood: Double?

    /// The share of simulated residents at least as unlikely, counting the individual as one; `nil` if it has no
    /// genotypes, or none at loci where its stratum has others.
    public let pValue: Double?

    /// The individual's row.
    public var id: Int { ordinal }

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - ordinal: The individual's row.
    ///   - stratum: The stratum it was sampled from.
    ///   - logLikelihood: The log-likelihood of its genotype, or `nil`.
    ///   - pValue: The P, or `nil`.
    public init(ordinal: Int, stratum: String, logLikelihood: Double?, pValue: Double?) {
        self.ordinal = ordinal
        self.stratum = stratum
        self.logLikelihood = logLikelihood
        self.pValue = pValue
    }
}
