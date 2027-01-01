//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Matrix+ScalarSubtraction.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Scalar subtraction to matrix
///
/// - Parameters:
///  - X: The matrix
///  - s: The number to take from every element.
/// - Returns: The matrix after scalar subtraction
public func -(X: Matrix, s: Double) -> Matrix {
    Matrix(X.rows, X.cols, (X.values - s))
}
