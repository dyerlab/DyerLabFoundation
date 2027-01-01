//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusMatchProbability.swift
//  PopulationGenetics
//
//  One locus's match probability.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The probability that a second individual has the same genotype at one locus.
public struct LocusMatchProbability: Sendable, Hashable, Identifiable {

    /// The locus's name.
    public let locus: String

    /// The genotype, `a:b`.
    public let genotype: String

    /// The match probability.
    public let probability: Double

    /// The locus's name.
    public var id: String { locus }

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - locus: The locus's name.
    ///   - genotype: The genotype, `a:b`.
    ///   - probability: The match probability.
    public init(locus: String, genotype: String, probability: Double) {
        self.locus = locus
        self.genotype = genotype
        self.probability = probability
    }
}
