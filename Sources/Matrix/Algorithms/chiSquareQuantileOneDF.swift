//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  chiSquareQuantileOneDF.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The chi-square quantile function (inverse CDF) for 1 degree of freedom.
///
/// Uses the exact closed form for 1 df: since `X² ~ χ²₁` when `X ~ N(0,1)`,
/// `qchisq(p, 1) = qnorm(0.5 + p/2)²`. Named explicitly for 1 df rather than
/// taking a general `df` parameter — that's the only case this is implemented
/// or validated for.
///
/// - Parameter p: A probability in `(0, 1)`.
/// - Returns: The value `x` such that `P(χ²₁ ≤ x) = p`.
public func chiSquareQuantileOneDF(_ p: Double) -> Double {
    let z = standardNormalQuantile(0.5 + p / 2.0)
    return z * z
}
