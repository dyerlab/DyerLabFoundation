//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraph.swift
//  PopulationGenetics
//
//  A direct, line-by-line port of gstudio's `popgraph()` (Dyer & Nason 2004)
//  — the population-graph-construction method built on canonical discriminant
//  analysis and conditional (partial-correlation) genetic covariance among
//  population centroids, rather than a simple pairwise-distance/threshold
//  network. Ported for numerical identity with the R implementation; see
//  `~/Coding/gstudio/R/popgraph.R` for the reference.
//
//  Created by Rodney Dyer on 2026.08.26.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Graph

/// Builds a population graph (Dyer & Nason 2004) from a multivariate data
/// matrix and a population/stratum label per row.
///
/// A direct port of gstudio's `popgraph(x, groups, alpha, tol)`. `x` is
/// typically produced by `GenotypeMatrix.multivariateMatrix()`, but any
/// numeric individuals×variables matrix works, matching R's `popgraph()`
/// accepting any numeric matrix (traditionally from gstudio's `to_mv()`).
///
/// - Parameters:
///   - x: An N×P numeric matrix (N individuals, P variables).
///   - groups: The population/stratum label for each of `x`'s `N` rows.
///   - alpha: Significance level for edge retention (default `0.05`).
///   - tol: Tolerance for retaining rotated/discriminant variables
///     (default `1.0e-4`).
/// - Returns: The population graph — one node per distinct group, sized by
///   within-group variance and connected by edges surviving the partial-
///   correlation chi-square test — or `nil` if any underlying decomposition
///   (PCA/SVD) fails.
public func PopulationGraph(x: Matrix, groups: [String], alpha: Double = 0.05, tol: Double = 1.0e-4) -> Graph? {
    estimatePopulationGraph(x: x, groups: groups, alpha: alpha, tol: tol)?.graph
}
