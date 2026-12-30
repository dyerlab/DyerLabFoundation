//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphDesign.swift
//  PopulationGenetics
//
//  The sampling design and dimensions behind a population graph: the "design" attribute of gstudio's
//  popgraph().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// What a population graph was estimated from, for judging whether the data can support it.
public struct PopulationGraphDesign: Sendable, Hashable, Codable {

    /// The strata, in node order.
    public let strata: [String]

    /// The individuals in each stratum.
    public let sizes: [Int]

    /// The rotated variables used: principal components of the genotypes that vary within strata.
    public let variables: Int

    /// The rotated variables dropped because they are constant within every stratum.
    public let constantWithin: Int

    /// The rank of the within-stratum variation.
    public let rankWithin: Int

    /// The number of discriminant axes among strata.
    public let rankBetween: Int

    /// The significance level for keeping an edge.
    public let alpha: Double

    /// The tolerance for keeping variables and axes.
    public let tolerance: Double

    /// The total number of individuals.
    public var individualCount: Int { sizes.reduce(0, +) }

    /// The within-stratum degrees of freedom, N − K.
    public var degreesOfFreedomWithin: Int { individualCount - strata.count }
}
