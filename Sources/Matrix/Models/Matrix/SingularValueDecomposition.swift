//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SingularValueDecomposition.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Computes the Singular Value Decomposition (SVD) of a matrix.
///
/// Decomposes matrix A into: **A = U × Σ × V'** where:
/// - U contains the left singular vectors
/// - Σ is a diagonal matrix of singular values (returned as vector d)
/// - V contains the right singular vectors
///
/// Uses LAPACK's `dgesdd` (divide-and-conquer SVD) via Accelerate framework for optimal performance.
///
/// - Parameter A: An M×N matrix to decompose
/// - Returns: A tuple containing:
///   - `U`: M×M matrix of left singular vectors
///   - `d`: Vector of singular values in descending order
///   - `V`: N×K matrix of right singular vectors (K = min(M,N))
///
///   Returns `nil` if SVD computation fails.
///
/// ## Example
/// ```swift
/// let A = Matrix(5, 3, ...)
/// if let svd = SingularValueDecomposition(A) {
///     // Reconstruct: A ≈ U * diag(d) * V'
///     let Sigma = Matrix.DiagonalMatrix(diagonal: svd.d)
///     let reconstructed = svd.U .* Sigma .* svd.V.transpose
/// }
/// ```
///
/// - Note: Singular values are returned in descending order.
public func SingularValueDecomposition(_ A: Matrix) -> (U: Matrix, d: Vector, V: Matrix)? {
    var M = Int32(A.rows);
    var N = Int32(A.cols);

    var LDA = M;
    var LDU = M;
    var LDV = N;

    var wkOpt = Double(0.0)
    var lWork = Int32(-1)
    var iWork = [Int32](repeating: 0, count: Int(8 * min(M, N)))
    var error = Int32(0)

    var d = Vector(repeating: 0.0, count: Int(min(M, N)))

    let U = Matrix(Int(LDU), Int(M))
    let V = Matrix(Int(LDV), Int(N))

    // Query and allocate the optimal workspace
    let _A = A.transpose
    var jobz: Int8 = 65 // It is 'A'
    dgesdd_(&jobz,
            &M, &N,
            &_A.values,
            &LDA, &d,
            &U.values,
            &LDU,
            &V.values, &LDV,
            &wkOpt, &lWork, &iWork,
            &error)

    // Catch any error
    if error != 0 {
        let logger = Logger()
        logger.notice("Could not allocate workspace for SVD decomposition.")
        return nil
    }

    lWork = Int32(wkOpt)
    var work = Vector(repeating: 0.0, count: Int(lWork))

    // Compute the singular value decomposition
    dgesdd_(&jobz,
            &M, &N,
            &_A.values,
            &LDA, &d, &U.values,
            &LDU, &V.values,
            &LDV,
            &work, &lWork, &iWork,
            &error)

    // Catch any error
    if error != 0 {
        let logger = Logger()
        logger.notice("Could not compute SVD.")
        return nil
    }

    let rows = Array(0..<V.rows)
    let cols = Array(0..<d.count)
    return (U.transpose, d, V.submatrix(rows, cols))

}
