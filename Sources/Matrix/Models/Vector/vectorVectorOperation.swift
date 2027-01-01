//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  vectorVectorOperation.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Generic function for performing Vector/Vector Operations
///
/// This is a convience function to make it easier to write all the operation code that follows.
///
/// - Parameters:
///   - operation: The LAPAC function to call
///   - x: The left `Vector`
///   - y: The right `Vector`
/// - Returns: The result of the `operaiton` function on the two vectors.
func vectorVectorOperation(_ operation: OperatorVectorVector, _ x: Vector, _ y: Vector) -> Vector {
    // vDSP reads `x.count` values from both, so a shorter `y` would be read past its end. Because `Vector` is
    // `[Double]`, these operators also shadow array concatenation, and a concatenation of unequal arrays mistaken
    // for one must stop here rather than return garbage.
    precondition(x.count == y.count, "Elementwise vector operations need vectors of equal length")
    var z = Vector(repeating: 0.0, count: x.count)
    operation(x, 1, y, 1, &z, 1, vDSP_Length(x.count))
    return z
}
