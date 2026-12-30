//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SimulatedLocus.swift
//  PopulationGenetics
//
//  One locus's allele frequencies in every simulated stratum.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A locus's allele frequencies among simulated strata.
public struct SimulatedLocus: Sendable, Hashable {

    /// The locus's name.
    public let name: String

    /// The alleles.
    public let alleles: [String]

    /// Frequencies by stratum, then allele.
    public let frequencies: [[Double]]

    /// Creates a locus.
    ///
    /// - Parameters:
    ///   - name: The locus's name.
    ///   - alleles: The alleles.
    ///   - frequencies: Frequencies by stratum, then allele.
    public init(name: String, alleles: [String], frequencies: [[Double]]) {
        self.name = name
        self.alleles = alleles
        self.frequencies = frequencies
    }
}
