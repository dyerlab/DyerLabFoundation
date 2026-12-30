//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EffectiveSizeProfile.swift
//  PopulationGenetics
//
//  How effective sizes may vary among strata when they are tuned to the observed diversity.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// The shape of the effective sizes that ``EffectiveSizeTuning`` fits.
public enum EffectiveSizeProfile: Sendable, Hashable {

    /// Log-linear along the axis, fitted to the observed slope of diversity: Ne ∝ exp(b z), with z the standardized
    /// position. Each absolute value of b in `grid` is tried, in increasing order. This is usually the better choice.
    case gradient(grid: [Double] = [0, 0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2])

    /// One size per stratum, fitted to its own relative diversity over `iterations` updates damped by `damping` and
    /// kept within `bounds`. With damping much above 1, most sizes collapse to the lower bound.
    case perStratum(iterations: Int = 10, damping: Double = 1, bounds: ClosedRange<Double> = 10...1000)

    /// Whether the settings are usable.
    var isValid: Bool {
        switch self {
        case .gradient(let grid):
            !grid.isEmpty && grid.allSatisfy { $0 >= 0 } && zip(grid, grid.dropFirst()).allSatisfy { $0 <= $1 }
        case .perStratum(let iterations, let damping, let bounds):
            iterations > 0 && damping.isFinite && bounds.lowerBound > 0 && bounds.lowerBound < bounds.upperBound
        }
    }
}
