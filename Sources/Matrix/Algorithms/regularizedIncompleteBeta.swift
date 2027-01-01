//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  regularizedIncompleteBeta.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The regularized incomplete beta function `Iₓ(a, b)`.
///
/// `Iₓ(a, b) = B(x; a, b) / B(a, b)`, the CDF of a Beta(`a`, `b`) random
/// variable evaluated at `x`. Evaluated with a Lentz continued-fraction
/// expansion (Numerical Recipes, §6.4) — accurate to near machine precision
/// for all `a, b > 0` and `x ∈ [0, 1]`.
///
/// - Parameters:
///   - x: Upper limit of integration, clamped to `[0, 1]`.
///   - a: First shape parameter (`> 0`).
///   - b: Second shape parameter (`> 0`).
/// - Returns: `Iₓ(a, b)` in `[0, 1]`.
public func regularizedIncompleteBeta(_ x: Double, _ a: Double, _ b: Double) -> Double {
    guard a > 0, b > 0 else { return .nan }
    if x <= 0 { return 0 }
    if x >= 1 { return 1 }

    let logBeta = lgamma(a + b) - lgamma(a) - lgamma(b)
        + a * log(x) + b * log1p(-x)
    let front = exp(logBeta)

    // The continued fraction converges quickly only on the side of the
    // distribution's mean where the tail is light; use the symmetry
    // Iₓ(a, b) = 1 − I₁₋ₓ(b, a) to always evaluate on that side.
    if x < (a + 1.0) / (a + b + 2.0) {
        return front * betaContinuedFraction(x, a, b) / a
    } else {
        return 1.0 - front * betaContinuedFraction(1.0 - x, b, a) / b
    }
}
