//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  popgraphCore.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Graph

/// The computation behind `PopulationGraph(x:groups:alpha:tol:)` — a direct port
/// of gstudio's `popgraph()` up to (and including) its `alpha`-threshold step,
/// stopping short of building the `Graph`.
///
/// - Parameters:
///   - x: The multivariate genotypes, a row for each individual.
///   - groups: The stratum of each row.
///   - alpha: The significance level an edge is kept at.
///   - tol: The smallest standard deviation of a principal component that is kept.
/// - Returns: The edges' conditional genetic distances, each node's size by its index, and the design behind them;
///   `nil` if the data leave nothing to estimate from.
func popgraphCore(x: Matrix,
                          groups: [String],
                          alpha: Double,
                          tol: Double) -> (D: Matrix, nodeSize: [Int: Double], design: PopulationGraphDesign)? {
    precondition(groups.count == x.rows, "groups must have one label per row of x")

    let N = Double(groups.count)
    let sortedGroups = Array(Set(groups)).sorted()
    let K = sortedGroups.count
    let counts = sortedGroups.map { group in Double(groups.filter { $0 == group }.count) }
    let priors = counts.map { $0 / N }
    let critVal = chiSquareQuantileOneDF(1.0 - alpha)

    // mv <- pcfit$x[, pcfit$sdev > tol]
    guard let pcfit = PRComp(x) else { return nil }
    let keepCols = pcfit.sdev.indices.filter { pcfit.sdev[$0] > tol }
    guard !keepCols.isEmpty else { return nil }
    var mv = pcfit.x.submatrix(Array(0..<pcfit.x.rows), keepCols)

    // pop.means, sigma.w
    var residual = mv - mv.groupMeansBroadcast(strata: groups)
    var sigmaW = (0..<mv.cols).map { c in sqrt(residual.getCol(c: c).variance) }

    // A rotated variable that is constant within every stratum has no within-stratum scale (1/sigma is huge or
    // infinite), so it leaves the analysis (gstudio >= 1.16).
    let varying = sigmaW.indices.filter { !(sigmaW[$0] < tol) }
    let constantWithin = sigmaW.count - varying.count
    if constantWithin > 0 {
        guard !varying.isEmpty else { return nil }
        let rows = Array(0..<mv.rows)
        mv = mv.submatrix(rows, varying)
        residual = residual.submatrix(rows, varying)
        sigmaW = varying.map { sigmaW[$0] }
    }
    let P = mv.cols
    let popMeans = mv.groupMeans(strata: groups)

    // scaling <- diag(1/sigma.w); X <- sqrt(fac) * residual %*% scaling
    var scaling = Matrix.DiagonalMatrix(diagonal: sigmaW.map { 1.0 / $0 })
    let fac = 1.0 / (N - Double(K))
    let X1 = (residual * sqrt(fac)) .* scaling

    guard let svd1 = SingularValueDecomposition(X1) else { return nil }
    let rank1 = svd1.d.filter { $0 > tol }.count
    let V1 = svd1.V.submatrix(Array(0..<svd1.V.rows), Array(0..<rank1))
    let Dinv1 = Matrix.DiagonalMatrix(diagonal: svd1.d[0..<rank1].map { 1.0 / $0 })
    scaling = scaling .* V1 .* Dinv1

    // mu <- colSums(Pop.priors %*% pop.means) == mv's plain grand column mean
    let mu = mv.colSum / Double(mv.rows)

    // X <- sqrt(N*priors/(K-1)) * scale(pop.means, center=mu) %*% scaling
    let centeredPopMeans = popMeans - broadcastRow(mu, rows: K)
    let weights2 = priors.map { sqrt(N * $0 / Double(K - 1)) }
    let X2 = scaleRows(centeredPopMeans .* scaling, by: weights2)

    guard let svd2 = SingularValueDecomposition(X2) else { return nil }
    let rank2 = svd2.d.filter { $0 > tol * svd2.d[0] }.count
    let V2 = svd2.V.submatrix(Array(0..<svd2.V.rows), Array(0..<rank2))
    scaling = scaling .* V2

    // means <- colMeans(pop.means) (unweighted across the K groups)
    let means = (0..<P).map { c in (0..<K).reduce(0.0) { $0 + popMeans[$1, c] } / Double(K) }

    // LDValues <- scale(mv, center=means) %*% scaling
    let ldValues = (mv - broadcastRow(means, rows: mv.rows)) .* scaling

    let allLD = ldValues.groupMeans(strata: groups)
    let allSD = ldValues.centroidVariance(strata: groups)
    let D = allLD.distanceMatrix
    D.rowNames = sortedGroups
    D.colNames = sortedGroups

    // Gower double-centering: distance -> covariance
    let C = D.asCovariance

    let correlation = Matrix(K, K, 1.0)
    for i in 0..<K {
        for j in 0..<K where i != j {
            correlation[i, j] = C[i, j] / sqrt(C[i, i] * C[j, j])
        }
    }

    // MASS::ginv(R) is an SVD-based Moore-Penrose pseudo-inverse, not a plain
    // LU inverse — required here since the correlation matrix among K group
    // centroids is routinely rank-deficient (its rank is capped by the
    // discriminant-space dimensionality, which is usually < K-1).
    let RI = MoorePenroseInverse(correlation)
    let partial = Matrix(K, K, 1.0)
    for i in 0..<K {
        for j in 0..<K where i != j {
            partial[i, j] = -1.0 * RI[i, j] / sqrt(RI[i, i] * RI[j, j])
        }
    }

    let eed = Matrix(K, K, 0.0)
    for i in 0..<K {
        for j in 0..<K {
            let sri = max(0.0, 1.0 - partial[i, j] * partial[i, j])
            eed[i, j] = -N * log(sri)
        }
    }

    for i in 0..<K {
        for j in 0..<K where eed[i, j] <= critVal {
            D[i, j] = 0.0
        }
    }

    // popSD <- scale(allSD, center=min(allSD), scale=TRUE) * 5 + 5
    let minSD = allSD.min() ?? 0.0
    let centeredSD = allSD.map { $0 - minSD }
    let divisor = sqrt(centeredSD.map { $0 * $0 }.reduce(0.0, +) / Double(K - 1))
    let nodeSize = Dictionary(uniqueKeysWithValues: centeredSD.enumerated().map { index, value in
        (index, (value / divisor) * 5.0 + 5.0)
    })

    let design = PopulationGraphDesign(strata: sortedGroups, sizes: counts.map { Int($0) }, variables: P,
                                       constantWithin: constantWithin, rankWithin: rank1, rankBetween: rank2,
                                       alpha: alpha, tolerance: tol)
    return (D: D, nodeSize: nodeSize, design: design)
}
