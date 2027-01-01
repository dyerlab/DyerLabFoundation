//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PRComp.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Performs Principal Component Analysis matching R's `prcomp()` function.
///
/// Equivalent to R's `prcomp(x, retx = TRUE, center = TRUE, scale. = FALSE)`.
/// Centers data to zero mean before decomposition but does not scale to unit variance.
///
/// - Parameter X: An N×P data matrix (N observations, P variables)
/// - Returns: A tuple containing:
///   - `sdev`: Vector of standard deviations (sqrt of eigenvalues) in descending order
///   - `rotation`: P×P matrix of eigenvectors (variable loadings on principal components)
///   - `x`: N×P matrix of principal component scores (rotated data)
///
///   Returns `nil` if SVD fails.
///
/// ## Example
/// ```swift
/// let data = Matrix(50, 4, ...)
/// if let pca = PRComp(data) {
///     // Variance explained by PC1
///     let var1 = pca.sdev[0] * pca.sdev[0]
///
///     // Total variance
///     let totalVar = pca.sdev.map { $0 * $0 }.sum
///
///     // Proportion variance explained
///     let propVar = var1 / totalVar
/// }
/// ```
///
/// - Note: Compatible with R output for easy cross-platform validation
public func PRComp(_ X: Matrix) -> (sdev: Vector, rotation: Matrix, x: Matrix)? {
    // Center the data
    let centered = Matrix(X.rows, X.cols, X.values)
    centered.center()

    // Perform SVD
    guard let s = SingularValueDecomposition(centered) else { return nil }

    // s.d contains the singular values. Standard deviations = s.d / sqrt(n - 1)
    let n = Double(centered.rows)
    let sdev = s.d / sqrt(n - 1.0)

    // s.V is the rotation matrix (eigenvectors)
    let rotation = s.V

    // Principal component scores = X_centered * rotation
    let x = centered .* rotation

    return (sdev, rotation, x)
}
