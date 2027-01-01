//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  pearsonCorrelation.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The Pearson product-moment correlation coefficient between two equal-length
/// vectors.
///
/// - Parameters:
///   - x: The first variable.
///   - y: The second variable, the same length as `x`.
/// - Returns: `r ∈ [-1, 1]`, or `.nan` if the vectors differ in length, have
///   fewer than two elements, or either has zero variance.
public func pearsonCorrelation(_ x: Vector, _ y: Vector) -> Double {
    guard x.count == y.count, x.count > 1 else { return .nan }

    let n = Double(x.count)
    let meanX = x.reduce(0, +) / n
    let meanY = y.reduce(0, +) / n

    var sxy = 0.0
    var sxx = 0.0
    var syy = 0.0
    for i in x.indices {
        let dx = x[i] - meanX
        let dy = y[i] - meanY
        sxy += dx * dy
        sxx += dx * dx
        syy += dy * dy
    }

    let denominator = (sxx * syy).squareRoot()
    guard denominator > 0 else { return .nan }
    return sxy / denominator
}
