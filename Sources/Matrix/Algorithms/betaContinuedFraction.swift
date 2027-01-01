//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  betaContinuedFraction.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Lentz's algorithm for the continued fraction in the incomplete beta function.
///
/// - Parameters:
///   - x: Where the incomplete beta function is evaluated, from 0 to 1.
///   - a: The first shape parameter.
///   - b: The second shape parameter.
/// - Returns: The fraction's value, after at most 300 terms.
func betaContinuedFraction(_ x: Double, _ a: Double, _ b: Double) -> Double {
    let tiny = 1.0e-30
    let epsilon = 3.0e-16
    let maxIterations = 300

    let qab = a + b
    let qap = a + 1.0
    let qam = a - 1.0

    var c = 1.0
    var d = 1.0 - qab * x / qap
    if abs(d) < tiny { d = tiny }
    d = 1.0 / d
    var result = d

    for m in 1...maxIterations {
        let mm = Double(m)
        let m2 = 2.0 * mm

        var numerator = mm * (b - mm) * x / ((qam + m2) * (a + m2))
        d = 1.0 + numerator * d
        if abs(d) < tiny { d = tiny }
        c = 1.0 + numerator / c
        if abs(c) < tiny { c = tiny }
        d = 1.0 / d
        result *= d * c

        numerator = -(a + mm) * (qab + mm) * x / ((a + m2) * (qap + m2))
        d = 1.0 + numerator * d
        if abs(d) < tiny { d = tiny }
        c = 1.0 + numerator / c
        if abs(c) < tiny { c = tiny }
        d = 1.0 / d
        let delta = d * c
        result *= delta

        if abs(delta - 1.0) < epsilon { break }
    }

    return result
}
