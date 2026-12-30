//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EffectiveSizes.swift
//  PopulationGenetics
//
//  The effective size of each stratum in a symmetric null.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// How many breeding individuals each simulated stratum has.
public enum EffectiveSizes: Sendable, Hashable {

    /// The same size everywhere.
    case uniform(Double)

    /// One size per stratum, by name, so that strata can differ in diversity through drift alone (see
    /// ``EffectiveSizeTuning``).
    case perStratum([String: Double])

    /// Whole sizes in the order of a list of strata.
    ///
    /// - Parameter strata: The strata.
    /// - Returns: At least 1 each, or `nil` if a stratum has no size or one isn't positive.
    func values(for strata: [String]) -> [Int]? {
        let sizes = strata.compactMap { stratum -> Double? in
            switch self {
            case .uniform(let size): size
            case .perStratum(let sizes): sizes[stratum]
            }
        }
        guard sizes.count == strata.count, sizes.allSatisfy({ $0 > 0 && $0.isFinite }) else { return nil }
        return sizes.map { max(1, Int($0.rounded(.toNearestOrEven))) }
    }
}
