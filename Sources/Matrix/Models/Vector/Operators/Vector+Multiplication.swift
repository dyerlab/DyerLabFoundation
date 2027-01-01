//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Vector+Multiplication.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Elementwise Multiplication Operator
///
/// - Parameters:
///   - lhs: The left vector
///   - rhs: The right vector
/// - Returns: The `Vector` resulting from the multiplication of both vectors.
public func *(lhs: Vector, rhs: Vector) -> Vector {
    vectorVectorOperation(vDSP_vmulD, lhs, rhs)
}
