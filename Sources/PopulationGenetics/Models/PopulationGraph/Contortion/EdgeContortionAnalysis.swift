//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionAnalysis.swift
//  PopulationGenetics
//
//  Edge contortion with bootstrap intervals, a port of gstudio's edge_contortion(x =, nboot =) that matches
//  its resamples draw for draw. Fixture: Fixtures/generate_contortion_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix

/// Measures how compressed or extended each edge of a population graph is in physical space, with intervals from
/// resampling individuals within strata.
///
/// Each replicate rebuilds the graph and re-estimates the reference; an edge it lacks takes the shortest-path distance
/// between its ends. The intervals reflect the sampling of individuals, not drift: a label says that an edge's
/// departure is estimated with confidence, not that gene flow along it is significantly reduced or enhanced.
public struct EdgeContortionAnalysis: Analysis {

    /// `AnalysisType.edgeContortion`.
    public static let analysisType: AnalysisType = .edgeContortion

    /// Every edge's contortion in the graph as given.
    public let contortions: EdgeContortions

    /// The intervals' confidence level.
    public let confidence: Double

    /// The graph's nodes.
    private let nodes: [String]

    /// Physical distances, in node order.
    private let physical: [[Double]]

    /// The genotypes behind the graph, row by row, and each row's stratum.
    private let rows: [[Double]]
    /// The stratum of each row of `rows`.
    private let groups: [String]

    /// Creates the analysis.
    ///
    /// - Parameters:
    ///   - graph: The population graph.
    ///   - data: The multivariate genotypes it was built from (see `GenotypeMatrix.multivariateMatrix()`).
    ///   - groups: The stratum of each row; the strata must be the graph's nodes.
    ///   - distances: Physical distances among the nodes, named or in node order; `nil` (the default) for great-circle
    ///     distances between the nodes' coordinates.
    ///   - reference: What to compare each edge with (default `ContortionReference.isolationByGraphDistance`).
    ///   - confidence: The intervals' confidence level (default 0.95).
    /// - Returns: `nil` if the strata aren't the nodes, one has fewer than ``minimumBootstrapStratum`` individuals, the
    ///   distances can't be used or the confidence isn't between 0 and 1.
    public init?(graph: Graph, data: Matrix, groups: [String], distances: Matrix? = nil,
                 reference: ContortionReference = .isolationByGraphDistance, confidence: Double = 0.95) {
        let nodes = graph.nodes.map(\.name)
        let distances = distances ?? graph.greatCircleDistances()
        guard data.rows == groups.count, Set(groups) == Set(nodes), confidence > 0, confidence < 1,
              strataTooSmallToBootstrap(groups).isEmpty,
              let contortions = EdgeContortions(graph: graph, distances: distances, reference: reference),
              let physical = graph.nodeOrdered(distances) else { return nil }
        self.contortions = contortions
        self.confidence = confidence
        self.nodes = nodes
        self.physical = physical
        self.groups = groups
        rows = (0..<data.rows).map { r in (0..<data.cols).map { data[r, $0] } }
    }

    /// Bootstraps the intervals.
    ///
    /// - Parameter options: The replicates (0 for no intervals) and seed.
    /// - Returns: Every edge's contortion and interval, or `nil` if the graph has no edges or the
    ///   task was cancelled.
    public func run(options: AnalysisOptions) -> EdgeContortionOutcome? {
        guard !contortions.edges.isEmpty else { return nil }
        // Individuals are drawn first, in order; the graphs can then be rebuilt in any order.
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        let members = Dictionary(grouping: groups.indices) { groups[$0] }
        let strata = members.keys.sorted()
        let samples = (0..<options.iterations).map { _ in
            strata.flatMap { stratum -> [Int] in
                let rows = members[stratum] ?? []
                return rng.sample(rows, size: rows.count, replace: true)
            }
        }
        let cancellation = TaskCancellation()
        let replicates = concurrentMap(count: samples.count) {
            cancellation.isCancelled ? nil : replicate(samples[$0])
        }
        if Task.isCancelled { return nil }
        let needed = max(10, (options.iterations + 1) / 2)
        let tail = (1 - confidence) / 2
        let edges = contortions.edges.enumerated().map { index, edge in
            let values = replicates.compactMap { $0?[index] }
            let interval = values.count < needed ? nil
                : empiricalQuantile(values, probability: tail)...empiricalQuantile(values, probability: 1 - tail)
            return EdgeContortionInterval(edge: edge, interval: interval)
        }
        return EdgeContortionOutcome(reference: contortions.reference, line: contortions.line, edges: edges,
                                     replicates: replicates.count { $0 != nil })
    }

    /// The observed edges' contortion in a graph rebuilt from resampled individuals.
    ///
    /// - Parameter sample: The rows drawn.
    /// - Returns: One value per observed edge, or `nil` if the graph or its reference can't be estimated.
    private func replicate(_ sample: [Int]) -> [Double?]? {
        let data = Matrix(sample.count, rows[0].count, sample.flatMap { rows[$0] })
        guard let graph = PopulationGraph(x: data, groups: sample.map { groups[$0] }), !graph.edges.isEmpty,
              let genetic = graph.nodeOrdered(graph.weightedDistanceMatrix()) else { return nil }
        let position = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })
        let order = nodes.compactMap { position[$0] }
        guard order.count == nodes.count else { return nil }
        let aligned = Matrix(nodes.count, nodes.count, order.flatMap { i in order.map { genetic[i][$0] } })
        var line: RegressionLine?
        if contortions.reference == .isolationByGraphDistance {
            line = EdgeContortions.isolationLine(genetic: aligned, physical: physical)
            guard line != nil else { return nil }
        }
        let distances = contortions.edges.map { edge -> Double in
            guard let i = position[edge.from], let j = position[edge.to] else { return .nan }
            return genetic[i][j]
        }
        return EdgeContortions.contortions(genetic: distances, physical: contortions.edges.map(\.distance), line: line)
    }
}
