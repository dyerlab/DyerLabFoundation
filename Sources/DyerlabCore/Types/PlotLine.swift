//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotLine.swift
//  DyerlabCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A straight line fitted to the points of a scatter plot, such as an isolation-by-distance regression.
///
/// It is estimated with the analysis and kept with the plot, so that whatever draws the plot draws the same line.
public struct PlotLine: Codable, Hashable, Sendable {
    /// The series whose points it was fitted to, or `nil` if the plot has one kind of point.
    public var series: String?
    /// The line's height where x is 0.
    public var intercept: Double
    /// The line's rise for each unit of x.
    public var slope: Double

    /// Creates a line.
    ///
    /// - Parameters:
    ///   - series: The series whose points it was fitted to (default `nil`, all of them).
    ///   - intercept: The line's height where x is 0.
    ///   - slope: The line's rise for each unit of x.
    public init(series: String? = nil, intercept: Double, slope: Double) {
        self.series = series
        self.intercept = intercept
        self.slope = slope
    }

    /// The line's height at a place.
    ///
    /// - Parameter x: The place on the x-axis.
    /// - Returns: The height.
    public func value(at x: Double) -> Double { intercept + slope * x }
}
