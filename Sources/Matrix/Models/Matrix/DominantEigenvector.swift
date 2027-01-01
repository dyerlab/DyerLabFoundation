//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DominantEigenvector.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Computes the dominant eigenvector using the power iteration method.
///
/// Iteratively computes the eigenvector corresponding to the largest eigenvalue (in magnitude)
/// of a square matrix. The eigenvector is normalized to unit length.
///
/// - Parameters:
///   - A: A square matrix
///   - tolerance: Convergence tolerance (default: 1e-6)
///   - maxIterations: Maximum iterations before giving up (default: 1000)
/// - Returns: The normalized dominant eigenvector, or `nil` if:
///   - Matrix is not square or empty
///   - Algorithm fails to converge
///   - Eigenvalue is zero
///
/// ## Example
/// ```swift
/// let A = Matrix(3, 3, [4.0, 1.0, 1.0, 1.0, 4.0, 1.0, 1.0, 1.0, 4.0])
/// if let v = DominantEigenvector(A: A) {
///     print("Dominant eigenvector:", v)
///     print("Magnitude:", v.magnitude)  // Should be ≈ 1.0
/// }
/// ```
///
/// - Note: For symmetric matrices, the dominant eigenvector corresponds to the largest eigenvalue.
///   For non-symmetric matrices, this finds the eigenvector for the eigenvalue with largest magnitude.
public func DominantEigenvector(A: Matrix, tolerance: Double = 1e-6, maxIterations: Int = 1000) -> Vector? {

    guard A.rows == A.cols, A.rows > 0 else { return nil }

    // Start with a random vector
    var v = Vector((0..<A.cols).map { _ in Double.random(in: -1.0...1.0) })

    // Normalize
    let norm = sqrt(v.reduce(0.0) { $0 + $1 * $1 })
    if norm == 0.0 { return nil }
    v = v.map { $0 / norm }
    var prevV = v

    for _ in 0..<maxIterations {
        // Multiply matrix by vector (square matrix, so rows == cols == v.count)
        var nextV = A .* v
        // Normalize
        let nextNorm = sqrt(nextV.reduce(0.0) { $0 + $1 * $1 })
        if nextNorm == 0.0 { return nil }
        nextV = nextV.map { $0 / nextNorm }
        // Check for convergence
        let diff = zip(nextV, prevV).map { abs($0 - $1) }.max() ?? 0.0
        if diff < tolerance {
            return nextV
        }
        prevV = nextV
        v = nextV
    }

    // If not converged, return nil
    return nil
}
