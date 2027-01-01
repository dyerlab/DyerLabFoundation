//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullReplicate.swift
//  PopulationGenetics
//
//  One simulated data set of a symmetric null: a row of gstudio's popgraph_null()$null.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The statistics of one data set simulated under symmetric migration.
public struct SymmetricNullReplicate: Sendable, Hashable {

    /// Its graph's statistics, or `nil` if no graph could be estimated.
    public let statistics: DirectionalGraphStatistics?

    /// The sample's Gst.
    public let gst: Double

    /// The sample's mean Hs.
    public let hs: Double

    /// Each stratum's Hs, averaged over loci.
    public let diversity: [Double]
}
