//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EffectiveSizeCandidate.swift
//  PopulationGenetics
//
//  One set of effective sizes tried by EffectiveSizeTuning and how well it reproduced the observed
//  diversity.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A trial of effective sizes: a row of gstudio's `tune_Ne()$history`.
public struct EffectiveSizeCandidate: Sendable, Hashable {

    /// The gradient b, or `nil` for a per-stratum fit.
    public let gradient: Double?

    /// The effective size of each stratum, in name order.
    public let sizes: [Int]

    /// The migration rate tuned with these sizes.
    public let migrationRate: Double

    /// Each stratum's mean simulated Hs.
    public let diversity: [Double]

    /// The mean simulated Gst.
    public let gst: Double

    /// The correlation of observed and simulated Hs across strata.
    public let correlation: Double

    /// The root-mean-square error of Hs relative to its mean.
    public let relativeError: Double

    /// The slope of simulated Hs on the axis.
    public let slope: Double
}
