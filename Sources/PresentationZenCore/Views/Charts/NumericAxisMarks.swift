//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NumericAxisMarks.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// The marks of a quantitative axis: five even ticks across a fixed range (so both ends get a label) or automatic
/// ticks, each labelled by an optional formatter.
///
/// A namespace for a builder function, because `AxisContent` can't be adopted outside Swift Charts.
enum NumericAxisMarks {
    /// The axis marks.
    ///
    /// - Parameters:
    ///   - domain: The axis range when it is fixed; `nil` lets Swift Charts place the ticks.
    ///   - format: Formats tick values; `nil` uses the default labels.
    /// - Returns: The marks.
    @AxisContentBuilder
    static func marks(domain: ClosedRange<Double>?, format: ((Double) -> String)?) -> some AxisContent {
        if let domain {
            AxisMarks(values: domain.axisTicks()) { value in
                mark(for: value, format: format)
            }
        } else {
            AxisMarks { value in
                mark(for: value, format: format)
            }
        }
    }

    /// The grid line, tick and label of one value.
    @AxisMarkBuilder
    private static func mark(for value: AxisValue, format: ((Double) -> String)?) -> some AxisMark {
        AxisGridLine()
        AxisTick()
        if let format, let number = value.as(Double.self) {
            AxisValueLabel { Text(format(number)) }
        } else {
            AxisValueLabel()
        }
    }
}
