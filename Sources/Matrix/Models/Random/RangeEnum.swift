//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RangeEnum.swift
//  Matrix
//
//  Created by Rodney Dyer on 2021.06.15.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Distribution types for random number generation.
///
/// Specifies the probability distribution to use when generating random vectors.
/// Used with `Vector.random(length:type:)`.
///
/// ## Available Distributions
///
/// - `.unitUniform`: Uniform distribution in the range [0, 1]
/// - `.signedUniform`: Uniform distribution in the range [-1, 1]
/// - `.standardNormal`: Standard normal distribution (mean = 0, standard deviation = 1)
///
/// ## Example
/// ```swift
/// let uniform = Vector.random(length: 100, type: .unitUniform)
/// let normal = Vector.random(length: 100, type: .standardNormal)
/// ```
public enum RangeEnum: Int, CaseIterable, Comparable {
    /// Uniform distribution in [0, 1]
    case unitUniform = 1

    /// Uniform distribution in [-1, 1]
    case signedUniform = 2

    /// Standard normal distribution (μ=0, σ=1)
    case standardNormal = 3

    /// Orders the distributions by raw value, which lets them be sorted.
    ///
    /// - Parameters:
    ///   - lhs: A distribution.
    ///   - rhs: Another distribution.
    /// - Returns: Whether `lhs` has the smaller raw value.
    public static func < (lhs: RangeEnum, rhs: RangeEnum) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
