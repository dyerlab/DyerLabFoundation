//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ClosedRange+AxisTicks.swift
//  PresentationZenCore
//
//  Swift Charts' automatic ticks can drop the label at either end of a fixed range; giving the values keeps them.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension ClosedRange where Bound == Double {
    /// Evenly spaced tick values from the lower bound to the upper bound, both included.
    ///
    /// - Parameter intervals: The number of gaps between ticks; at least 1.
    /// - Returns: `intervals + 1` values, or the single bound when the range is empty.
    func axisTicks(intervals: Int = 4) -> [Double] {
        guard upperBound > lowerBound else { return [lowerBound] }
        let count = Swift.max(intervals, 1)
        let step = (upperBound - lowerBound) / Double(count)
        return (0...count).map { lowerBound + Double($0) * step }
    }
}
