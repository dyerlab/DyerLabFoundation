//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DirectionalGraphStatistics.swift
//  PopulationGenetics
//
//  The directional statistics of one population graph, and how strongly node degree shapes it (gstudio's
//  .pgn_stats()).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Matrix

/// A population graph's directional statistics, compared between the observed graph and symmetric nulls.
///
/// A statistic that can't be computed for a graph (one without edges, say) is `.nan`.
public struct DirectionalGraphStatistics: Sendable, Hashable {

    /// ΔR²: adjusted R² of dcGD on separation less R² of cGD.
    public let deltaR2: Double

    /// R² of cGD on separation.
    public let r2CGD: Double

    /// The dcGD slope for forward pairs over that for reverse pairs.
    public let slopeRatio: Double

    /// Spearman's r between the source–sink scores and position along the axis.
    public let sourceSinkCorrelation: Double

    /// The share of the edge asymmetries' variance that degree explains.
    public let degreeShare: Double

    /// The graph's connected components.
    public let components: Int

    /// The correlation of the source–sink scores with their degree-only values.
    public let degreeScoreCorrelation: Double

    /// The variance of node degree.
    public let degreeVariance: Double

    /// The largest node degree over the mean.
    public let maximumOverMeanDegree: Double

    /// Computes the statistics.
    ///
    /// - Parameters:
    ///   - graph: The population graph.
    ///   - axis: Each node's position along the hypothesized axis of flow.
    ///   - separation: The pairs' separation and direction, for the isolation comparison.
    ///   - gamma: The bandwidth multiplier.
    init(graph: Graph, axis: [String: Double], separation: GraphSeparation, gamma: Double) {
        let isolation = DirectionalIsolationByGraphDistance(graph: graph, separation: separation, gamma: gamma)
        let scores = SourceSinkScores(graph: graph, gamma: gamma)
        deltaR2 = isolation?.deltaR2 ?? .nan
        r2CGD = isolation?.r2CGD ?? .nan
        slopeRatio = isolation?.slopeRatio ?? .nan
        sourceSinkCorrelation = scores.map { result in
            spearmanCorrelation(mergeNearTies(result.scores.map(\.s)),
                                result.scores.map { axis[$0.stratum] ?? .nan })
        } ?? .nan
        degreeShare = scores?.degreeShare ?? .nan
        degreeScoreCorrelation = scores?.corSS0 ?? .nan
        components = Set(graph.componentMembership()).count
        let degrees = Vector(graph.neighbourLists().map { Double($0.count) })
        let mean = degrees.reduce(0, +) / Double(degrees.count)
        degreeVariance = degrees.count > 1 ? degrees.variance : .nan
        maximumOverMeanDegree = mean > 0 ? (degrees.max() ?? .nan) / mean : .nan
    }
}
