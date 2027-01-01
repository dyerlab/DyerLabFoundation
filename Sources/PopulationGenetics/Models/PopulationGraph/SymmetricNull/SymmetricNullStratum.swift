//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullStratum.swift
//  PopulationGenetics
//
//  One stratum of a symmetric null: its sample, effective size, and observed and simulated diversity.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// How well a symmetric null reproduces one stratum's diversity.
public struct SymmetricNullStratum: Sendable, Hashable, Identifiable {

    /// The stratum's name.
    public let stratum: String

    /// The individuals sampled.
    public let sampleSize: Int

    /// The effective size simulated.
    public let effectiveSize: Int

    /// The observed Hs, unbiased and averaged over loci.
    public let observedDiversity: Double

    /// The mean simulated Hs.
    public let simulatedDiversity: Double

    /// The stratum's name.
    public var id: String { stratum }
}
