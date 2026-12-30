//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StratumSampling.swift
//  PopulationGenetics
//
//  How well one stratum was sampled for a population graph.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A stratum's sample and the diversity it holds.
public struct StratumSampling: Sendable, Hashable, Identifiable {

    /// The stratum's name.
    public let stratum: String

    /// The individuals sampled.
    public let sampleSize: Int

    /// The unbiased Hs, averaged over loci polymorphic in the data.
    public let diversity: Double

    /// The median, over those loci, of the heterozygotes expected in the sample, n·Hs.
    public let medianHeterozygotes: Double

    /// Their mean.
    public let meanHeterozygotes: Double

    /// Their minimum.
    public let minimumHeterozygotes: Double

    /// The loci with more than one allele in the stratum.
    public let polymorphicLoci: Int

    /// The mean number of alleles per locus seen in the stratum.
    public let alleles: Double

    /// The stratum's name.
    public var id: String { stratum }
}
