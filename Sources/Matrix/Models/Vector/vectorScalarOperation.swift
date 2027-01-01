//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  vectorScalarOperation.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Utilitiy function to run all the individual operators 'cuz I'm lazy and do not want to repeat the same code ell over
/// the place.
///
/// - Parameters:
///   - operation: The vDSP vector–scalar routine.
///   - x: The vector operand.
///   - s: The scalar operand.
/// - Returns: The element-wise result.
func vectorScalarOperation(_ operation: OperatorVectorScalar, _ x: Vector, _ s: Double) -> Vector {
    var ret = Vector(repeating: 0.0, count: x.count)
    var y = s
    operation(x, 1, &y, &ret, 1, vDSP_Length(x.count))
    return ret
}
