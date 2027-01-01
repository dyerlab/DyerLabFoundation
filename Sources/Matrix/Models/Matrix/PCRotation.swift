//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PCRotation.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Performs Principal Component Analysis (PCA) on a data matrix.
///
/// Computes PCA using Singular Value Decomposition after centering the data. The data matrix
/// is centered to have zero mean columns before decomposition.
///
/// - Parameter X: An N×P data matrix (N observations, P variables)
/// - Returns: A tuple containing:
///   - `d`: Vector of standard deviations (sqrt of eigenvalues)
///   - `V`: P×P matrix of eigenvectors (principal component loadings)
///   - `X`: N×P matrix of principal component scores
///
///   Returns `nil` if SVD fails.
///
/// ## Example
/// ```swift
/// let data = Matrix(100, 5, ...)  // 100 observations, 5 variables
/// if let pca = PCRotation(data) {
///     print("PC1 variance:", pca.d[0] * pca.d[0])
///     print("Loadings:", pca.V)
///     print("Scores:", pca.X)
/// }
/// ```
///
/// - Note: The returned eigenvalues are in descending order (PC1, PC2, ...).
public func PCRotation(_ X: Matrix) -> (d: Vector, V: Matrix, X: Matrix)? {
    let A = Matrix(X.rows, X.cols, X.values)
    A.center()

    guard let s = SingularValueDecomposition(A) else { return nil }

    let d = s.d / (sqrt(max(1.0, Double(A.rows)-1.0)))
    let V = s.V
    let scores = X .* V

    return (d, V, scores)
}
