//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Matrix+ScalarMultiplication.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Scalar multiplication to matrix
///
/// - Parameters:
///  - X: The matrix
///  - s: The number to multiply every element by.
/// - Returns: The matrix after scalar multiplication
public func *(X: Matrix, s: Double) -> Matrix {
    Matrix(X.rows, X.cols, (X.values * s))
}
