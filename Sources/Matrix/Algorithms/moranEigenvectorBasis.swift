//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  moranEigenvectorBasis.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The orthonormal Moran eigenvector basis (`n − 1` columns, descending
/// eigenvalue order) of a weight matrix — gstudio's `.mem_basis()`, as
/// `adespatial::scores.listw(MEM.autocor = "all")`.
///
/// The weight matrix is doubly centred with uniform weights (`ade4::bicenter.wt`)
/// and eigendecomposed; the null eigenvector (the constant) is removed. If the
/// null eigenvalue is repeated, that eigenspace is re-orthonormalised against
/// the constant vector first (R's `qr.Q(qr(cbind(wt, V0)))`).
///
/// - Parameter weights: An `n × n` spatial weight matrix.
/// - Returns: An `n × (n − 1)` matrix, or `nil` if there is no null eigenvalue
///   or the eigendecomposition fails.
func moranEigenvectorBasis(_ weights: Matrix) -> Matrix? {
    let n = weights.rows
    let wt = 1.0 / Double(n)

    // Symmetrise ((W + Wᵀ)/2 is exact for an already symmetric W).
    var W = [[Double]](repeating: [Double](repeating: 0, count: n), count: n)
    for i in 0..<n { for j in 0..<n { W[i][j] = (weights[i, j] + weights[j, i]) / 2.0 } }

    // ade4::bicenter.wt with uniform row/column weights.
    let rowMean = (0..<n).map { j in (0..<n).reduce(0.0) { $0 + wt * W[$1][j] } }   // colSums(wt * W)
    var colMean = (0..<n).map { j in (0..<n).reduce(0.0) { $0 + wt * W[j][$1] } }   // colSums(wt * t(W))
    let grand = rowMean.reduce(0.0) { $0 + $1 * wt }
    colMean = colMean.map { $0 - grand }

    let X = Matrix(n, n, 0.0)
    let sqrtWt = wt.squareRoot()
    for i in 0..<n {
        for j in 0..<n {
            X[i, j] = (W[i][j] - rowMean[j] - colMean[i]) * sqrtWt * sqrtWt
        }
    }

    guard let eigen = SymmetricEigendecomposition(X) else { return nil }
    let maxAbs = eigen.values.map { abs($0) }.max() ?? 0
    guard maxAbs > 0 else { return nil }
    // isTRUE(all.equal(v, 0)) <=> |v| < sqrt(.Machine$double.eps).
    let tolerance = Double.ulpOfOne.squareRoot()
    let nullIndices = eigen.values.indices.filter { abs(eigen.values[$0] / maxAbs) < tolerance }
    guard let firstNull = nullIndices.first else { return nil }

    var columns = (0..<n).map { eigen.vectors.getCol(c: $0) }
    if nullIndices.count > 1 {
        // R: q <- qr.Q(qr(cbind(wt, V0))); V0 <- q[, -ncol(q)]. The first column
        // of q is the constant direction (it lands at nullIndices[0] and is
        // dropped below); the rest orthonormalise V0's first m − 1 columns
        // against it and each other (Gram-Schmidt spans the same subspace).
        var basis: [Vector] = [Vector(repeating: 1.0 / Double(n).squareRoot(), count: n)]
        for index in nullIndices.dropLast() {
            var v = columns[index]
            for q in basis {
                let projection = zip(v, q).reduce(0.0) { $0 + $1.0 * $1.1 }
                v = zip(v, q).map { $0 - projection * $1 }
            }
            let norm = v.reduce(0.0) { $0 + $1 * $1 }.squareRoot()
            basis.append(norm > 0 ? v.map { $0 / norm } : v)
        }
        for (position, index) in nullIndices.enumerated() { columns[index] = basis[position] }
    }

    let kept = (0..<n).filter { $0 != firstNull }
    let mem = Matrix(n, kept.count, 0.0)
    // adespatial divides by sqrt(wt) and msr by sqrt(n); with uniform weights
    // the two cancel exactly in value, kept here for fidelity to R.
    let rescale = 1.0 / sqrtWt / Double(n).squareRoot()
    for (column, index) in kept.enumerated() {
        for i in 0..<n { mem[i, column] = columns[index][i] * rescale }
    }
    return mem
}
