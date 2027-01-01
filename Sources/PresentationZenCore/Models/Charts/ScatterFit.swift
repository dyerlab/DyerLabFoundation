//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ScatterFit.swift
//  PresentationZenCore
//
//  The same least-squares formula as Matrix's `RegressionLine` (R's `coef(lm(y ~ x))`), repeated here because
//  PresentationZenCore can't depend on Matrix. If `RegressionLine` moves to DyerlabCore, use it instead.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A least-squares line through one series' points, spanning their x range.
struct ScatterFit: Hashable, Sendable {
    /// The series the line belongs to; empty when the plot has no series.
    let series: String
    /// The line's intercept.
    let intercept: Double
    /// The line's slope.
    let slope: Double
    /// The smallest x among the series' points.
    let minimumX: Double
    /// The largest x among the series' points.
    let maximumX: Double

    /// Fits a line to points, or `nil` with fewer than `minimumPoints` points or no spread in x.
    ///
    /// - Parameters:
    ///   - series: The series the points belong to.
    ///   - points: The points.
    ///   - minimumPoints: The fewest points a line is fitted to; at least 2.
    init?(series: String, points: [(x: Double, y: Double)], minimumPoints: Int) {
        guard points.count >= max(minimumPoints, 2) else { return nil }
        let count = Double(points.count)
        let meanX = points.map(\.x).reduce(0, +) / count
        let meanY = points.map(\.y).reduce(0, +) / count
        let sxy = points.reduce(0.0) { $0 + ($1.x - meanX) * ($1.y - meanY) }
        let sxx = points.reduce(0.0) { $0 + ($1.x - meanX) * ($1.x - meanX) }
        guard sxx > 0 else { return nil }
        self.series = series
        slope = sxy / sxx
        intercept = meanY - slope * meanX
        minimumX = points.map(\.x).min() ?? meanX
        maximumX = points.map(\.x).max() ?? meanX
    }

    /// The line's value at `x`.
    ///
    /// - Parameter x: Where on the x-axis.
    /// - Returns: The line's height there.
    func value(at x: Double) -> Double {
        intercept + slope * x
    }
}
