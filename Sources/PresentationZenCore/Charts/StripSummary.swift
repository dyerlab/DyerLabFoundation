//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StripSummary.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The center a ``StripPlot`` marks for each group.
public enum StripSummary: Hashable, Sendable {
    /// No mark; the points alone.
    case none
    /// The arithmetic mean.
    case mean
    /// The median.
    case median

    /// This summary of some values, or `nil` for ``none`` or no values.
    ///
    /// - Parameter values: The group's values.
    /// - Returns: The mean or median.
    func value(of values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        switch self {
        case .none:
            return nil
        case .mean:
            return values.reduce(0, +) / Double(values.count)
        case .median:
            let sorted = values.sorted()
            let middle = sorted.count / 2
            return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
        }
    }
}
