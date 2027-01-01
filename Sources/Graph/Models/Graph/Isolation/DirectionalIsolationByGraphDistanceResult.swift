//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalIsolationByGraphDistanceResult.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``DirectionalIsolationByGraphDistance(graph:separation:gamma:)``
/// — the fields of gstudio's `ibgd(mode = "dcGD")` `htest`. There is no p-value:
/// the two fits use different responses, so they are not nested.
public struct DirectionalIsolationByGraphDistanceResult: Sendable, Equatable {
    /// `ΔR² = adjusted R²_dcGD − R²_cGD`. Positive favours the directional
    /// description; `≤ 0` is an absence of evidence for asymmetry, not evidence
    /// of symmetry.
    public let deltaR2: Double
    /// Number of ordered population pairs in the dcGD fit.
    public let pairs: Int
    /// `R²` of cGD on separation.
    public let r2CGD: Double
    /// Adjusted `R²` of `dcGD ~ d + d:reverse`.
    public let adjustedR2DCGD: Double
    /// Slope for forward (downstream) pairs.
    public let forwardSlope: Double
    /// Slope for reverse (upstream) pairs.
    public let reverseSlope: Double
    /// `forwardSlope / reverseSlope`; below one means genetic distance
    /// accumulates more slowly downstream.
    public let slopeRatio: Double
    /// The dcGD bandwidth multiplier used.
    public let gamma: Double
}
