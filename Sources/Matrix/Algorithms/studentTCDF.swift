//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  studentTCDF.swift
//  Matrix
//
//  Student's t distribution and the regularized incomplete beta function it
//  depends on. Added to support the two-sided Pearson correlation test used by
//  `Graph`'s `TestCongruence` (a port of gstudio's `test_congruence()`), which
//  reproduces R's `cor.test(method = "pearson")` p-value exactly.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The CDF of Student's t distribution: `P(T ≤ t)` for `T ~ t(df)`.
///
/// Matches R's `pt(t, df)`. Implemented via
/// ``regularizedIncompleteBeta(_:_:_:)`` using
/// `P(T ≤ t) = 1 − ½ I_{df/(df+t²)}(df/2, ½)` for `t > 0` and the mirror
/// image for `t ≤ 0`.
///
/// - Parameters:
///   - t: The value at which to evaluate the CDF.
///   - degreesOfFreedom: `df > 0`.
/// - Returns: `P(T ≤ t)`, or `.nan` if `degreesOfFreedom` is not positive.
public func studentTCDF(_ t: Double, degreesOfFreedom: Double) -> Double {
    guard degreesOfFreedom > 0 else { return .nan }
    if t == 0 { return 0.5 }

    let x = degreesOfFreedom / (degreesOfFreedom + t * t)
    let halfTail = 0.5 * regularizedIncompleteBeta(x, degreesOfFreedom / 2.0, 0.5)
    return t > 0 ? 1.0 - halfTail : halfTail
}
