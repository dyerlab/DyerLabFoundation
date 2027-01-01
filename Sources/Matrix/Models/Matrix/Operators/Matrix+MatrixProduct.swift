//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Matrix+MatrixProduct.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Matrix multiplication
///
/// This is the more complicated matrix multiplication requiring that the columns of the left matrix equal the rows of
/// the right matrix
///   and the result is the size of the rows of the left and the columns of the right.
/// - Parameters:
///  - lhs: The left matrix
///  - rhs: The right matrix
/// - Returns: A matrix resulting from matrix multiplication
public func .*(lhs: Matrix, rhs: Matrix) -> Matrix {
    let ret = Matrix(lhs.rows, rhs.cols)
    vDSP_mmulD(lhs.values, 1,
                rhs.values, 1,
                &ret.values, 1,
                vDSP_Length(lhs.rows),
                vDSP_Length(rhs.cols),
                vDSP_Length(lhs.cols))
    return ret
}
