//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Vector+ScalarMultiplication.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Scalar muiltiplication to vector
///
/// - Parameters:
///   - v: The `Vector`
///   - s: A `Double` scalar value
/// - Returns: The vector resulting from scalar addition
public func *(v: Vector, s: Double) -> Vector {
    vectorScalarOperation(vDSP_vsmulD, v, s)
}
