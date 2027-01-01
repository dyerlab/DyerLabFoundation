//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BoxSummary.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A per-category median/standard-deviation summary, for box plots.
///
/// Replaces the legacy `BoxPlotPoint`.
public struct BoxSummary: Identifiable, Hashable, Sendable {
    /// The category, which is unique among a plot's boxes.
    public var id: String { category }
    /// The category name; also this instance's `id`.
    public let category: String
    /// The category's median value.
    public let median: Double
    /// The category's standard deviation.
    public let sd: Double

    /// Creates a box summary.
    ///
    /// - Parameters:
    ///   - category: The category name; also this instance's `id`.
    ///   - median: The category's median value.
    ///   - sd: The category's standard deviation.
    public init(category: String, median: Double, sd: Double) {
        self.category = category
        self.median = median
        self.sd = sd
    }
}
