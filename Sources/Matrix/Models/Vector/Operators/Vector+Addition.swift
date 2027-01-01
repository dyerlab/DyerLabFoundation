//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Vector+Addition.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Elementwise Addition Operator
///
/// - Parameters:
///   - lhs: The left vector
///   - rhs: The right vector
/// - Returns: The `Vector` resulting from the addition of both vectors.
public func +(lhs: Vector, rhs: Vector) -> Vector {
    vectorVectorOperation(vDSP_vaddD, lhs, rhs)
}
