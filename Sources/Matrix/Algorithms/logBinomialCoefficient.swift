//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  logBinomialCoefficient.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Natural log of the binomial coefficient C(n, k), via the log-gamma function so
/// large populations don't overflow intermediate factorials.
///
/// - Parameters:
///   - n: The number of things to choose from.
///   - k: The number chosen, from 0 to `n`.
/// - Returns: The logarithm of C(n, k).
func logBinomialCoefficient(_ n: Int, _ k: Int) -> Double {
    lgamma(Double(n + 1)) - lgamma(Double(k + 1)) - lgamma(Double(n - k + 1))
}
