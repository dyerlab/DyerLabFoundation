//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Vector+DotProduct.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// The Dot Product of two vectors.
///
/// The dot product is the element-wise mutlication and the sum of the two passed vectors.
///
/// - Parameters:
///   - lhs: The left vector
///   - rhs: The right vector
/// - Returns: The sum of the element-wise multiplciation of the two vectors.
public func .*(lhs: Vector, rhs: Vector) -> Double {
    var ret: Double = 0.0
    vDSP_dotprD(lhs, 1, rhs, 1, &ret, vDSP_Length(lhs.count))
    return ret
}
