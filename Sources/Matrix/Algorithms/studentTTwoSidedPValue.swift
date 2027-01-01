//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  studentTTwoSidedPValue.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Two-sided p-value for a Student's t statistic: `2 · P(T ≤ −|t|)`.
///
/// Matches the p-value R's `cor.test(method = "pearson")` and `t.test` report.
///
/// - Parameters:
///   - t: The observed t statistic.
///   - degreesOfFreedom: `df > 0`.
/// - Returns: The two-sided p-value in `[0, 1]`, or `.nan` if `degreesOfFreedom` is not positive.
public func studentTTwoSidedPValue(_ t: Double, degreesOfFreedom: Double) -> Double {
    guard degreesOfFreedom > 0 else { return .nan }
    return min(1.0, 2.0 * studentTCDF(-abs(t), degreesOfFreedom: degreesOfFreedom))
}
