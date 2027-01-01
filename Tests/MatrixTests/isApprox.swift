//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  isApprox.swift
//  MatrixTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Compares two scalars with a combined absolute/relative tolerance.
///
/// Numerical results from Accelerate (`vDSP`, BLAS, LAPACK) are not guaranteed to be
/// bit-identical to the same computation done with Swift scalar math, so tests of
/// computed values should compare with a tolerance rather than `==`.
func isApprox(_ a: Double, _ b: Double, tolerance: Double = 1e-9) -> Bool {
    if a == b { return true }
    if a.isNaN || b.isNaN { return false }
    let diff = abs(a - b)
    if diff <= tolerance { return true }                       // absolute
    return diff <= tolerance * Swift.max(abs(a), abs(b))       // relative
}

/// Element-wise tolerant comparison of two vectors.
func isApprox(_ a: [Double], _ b: [Double], tolerance: Double = 1e-9) -> Bool {
    guard a.count == b.count else { return false }
    return zip(a, b).allSatisfy { isApprox($0, $1, tolerance: tolerance) }
}

/// Tolerant comparison of two `Float` values.
func isApprox(_ a: Float, _ b: Float, tolerance: Float = 1e-5) -> Bool {
    if a == b { return true }
    if a.isNaN || b.isNaN { return false }
    let diff = abs(a - b)
    if diff <= tolerance { return true }
    return diff <= tolerance * Swift.max(abs(a), abs(b))
}
