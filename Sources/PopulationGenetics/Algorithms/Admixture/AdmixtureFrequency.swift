//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureFrequency.swift
//  PopulationGenetics
//
//  One allele's estimated frequency in one ancestral cluster.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The frequency of an allele in an ancestral cluster.
public struct AdmixtureFrequency: Sendable, Hashable {

    /// The cluster, from 0.
    public let cluster: Int

    /// The locus's name.
    public let locus: String

    /// The allele's label.
    public let allele: String

    /// Its frequency in the cluster.
    public let frequency: Double

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - cluster: The cluster, from 0.
    ///   - locus: The locus's name.
    ///   - allele: The allele's label.
    ///   - frequency: Its frequency in the cluster.
    public init(cluster: Int, locus: String, allele: String, frequency: Double) {
        self.cluster = cluster
        self.locus = locus
        self.allele = allele
        self.frequency = frequency
    }
}
