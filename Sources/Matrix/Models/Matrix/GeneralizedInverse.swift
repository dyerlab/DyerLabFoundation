//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneralizedInverse.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Computes the generalized inverse of a square matrix.
///
/// Uses LU decomposition via LAPACK's `dgetrf` and `dgetri` routines from the Accelerate framework.
/// The generalized inverse satisfies: A × A⁻¹ ≈ I
///
/// - Parameter X: A square matrix
/// - Returns: The inverse matrix, or an empty matrix (0×0) if:
///   - The matrix is not square
///   - The matrix is singular (not invertible)
///   - LU factorization fails
///
/// ## Example
/// ```swift
/// let A = Matrix(2, 2, [4.0, 7.0, 2.0, 6.0])
/// let Ainv = GeneralizedInverse(A)
/// let I = A .* Ainv  // Should be approximately identity
/// ```
///
/// - Warning: If the matrix is nearly singular, results may be numerically unstable.
public func GeneralizedInverse(_ X: Matrix) -> Matrix {

    if X.rows != X.cols {
        return Matrix(0,0)
    }

    let Y = Matrix(X.rows, X.cols, X.values)
    var M = Int32(X.rows)
    var N = M
    var LDA = N
    var pivot = [Int32](repeating: 0, count: Int(N))
    var wkOpt = Double(0.0)
    var lWork = Int32(-1)
    var error: Int32 = 0

    dgetrf_(&M, &N, &(Y.values), &LDA, &pivot, &error)

    if error != 0 {
        Logger().notice("Could not compute LU factorization (dgetrf_).")
        return Matrix(0,0)
    }

    /* Query and allocate the optimal workspace */
    dgetri_(&N, &(Y.values), &LDA, &pivot, &wkOpt, &lWork, &error)
    lWork = Int32(wkOpt)
    var work = Vector(repeating: 0.0, count: Int(lWork))

    /* Compute inversed matrix */
    dgetri_(&N, &(Y.values), &LDA, &pivot, &work, &lWork, &error)

    if error != 0 {
        Logger().notice("Could not invert matrix (dgetri_).")
        return Matrix(0,0)
    }

    return Y
}
