//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Matrix+Multiplication.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Matrix element-wise multiplication
///
/// - Parameters:
///  - lhs: The left matrix
///  - rhs: The right matrix
/// - Returns: A matrix resulting from element-wise multiplication, or an empty 0×0 matrix if dimensions differ.
public func *(lhs: Matrix, rhs: Matrix) -> Matrix {
    guard lhs.rows == rhs.rows && lhs.cols == rhs.cols else { return Matrix(0, 0) }
    return Matrix(lhs.rows, lhs.cols, lhs.values * rhs.values)
}
