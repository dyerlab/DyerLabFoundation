//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortion.swift
//  Graph
//
//  Compression and extension of a population graph's edges in physical space, a port of the estimates of
//  gstudio's edge_contortion() (1.17). The bootstrap, which needs genotypes, is EdgeContortionAnalysis in
//  PopulationGenetics. Fixture: Tests/PopulationGeneticsTests/Fixtures/generate_contortion_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// How much one edge is distorted when the graph is placed in physical space.
public struct EdgeContortion: Sendable, Hashable {

    /// One end of the edge.
    public let from: String

    /// The other end.
    public let to: String

    /// The edge's weight: its conditional genetic distance.
    public let weight: Double

    /// The physical (or other non-genetic) distance between its ends; `nil` if unknown or not positive.
    public let distance: Double?

    /// The log ratio of the edge's genetic distance to its reference, 0 for the graph's typical edge.
    ///
    /// Positive edges are compressed: genetically longer than their physical length implies, suggesting a barrier.
    /// Negative edges are extended: genetically shorter, suggesting long-distance dispersal, a corridor or a recent
    /// connection. `nil` without a usable physical distance or positive expectation.
    public let contortion: Double?
}

/// Every edge's contortion, and the fit it was measured against.
public struct EdgeContortions: Sendable, Hashable {

    /// What the edges were compared with.
    public let reference: ContortionReference

    /// One row per undirected edge, in the graph's edge order.
    public let edges: [EdgeContortion]

    /// The isolation-by-graph-distance line, or `nil` for ``ContortionReference/typicalEdge``.
    public let line: RegressionLine?

    /// Measures the contortion of a graph's edges.
    ///
    /// - Parameters:
    ///   - graph: An undirected graph whose edge weights are genetic distances.
    ///   - distances: Physical, ecological or resistance distances among the nodes, matched by row and column names
    ///     when they include every node, or else in node order.
    ///   - reference: What to compare each edge with (default ``ContortionReference/isolationByGraphDistance``).
    /// - Returns: `nil` if the distances don't cover the nodes, or fewer than three connected pairs have a distance to
    ///   fit the line to.
    public init?(graph: Graph, distances: Matrix, reference: ContortionReference = .isolationByGraphDistance) {
        guard let physical = graph.nodeOrdered(distances) else { return nil }
        let position = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.name, $0) })
        let list = graph.undirectedEdgeList()
        var line: RegressionLine?
        if reference == .isolationByGraphDistance {
            line = Self.isolationLine(genetic: graph.weightedDistanceMatrix(), physical: physical)
            guard line != nil else { return nil }
        }
        let lengths = list.map { edge -> Double? in
            guard let i = position[edge.from], let j = position[edge.to] else { return nil }
            return physical[i][j].isFinite && physical[i][j] > 0 ? physical[i][j] : nil
        }
        let values = Self.contortions(genetic: list.map(\.weight), physical: lengths, line: line)
        self.reference = reference
        self.line = line
        edges = zip(list, zip(lengths, values)).map { edge, value in
            EdgeContortion(from: edge.from, to: edge.to, weight: edge.weight, distance: value.0, contortion: value.1)
        }
    }

    /// The least-squares line of genetic on physical distance over connected pairs with a physical distance.
    ///
    /// - Parameters:
    ///   - genetic: Shortest-path genetic distances, in node order.
    ///   - physical: Physical distances, in node order.
    /// - Returns: The line, or `nil` with fewer than three pairs or no variation in distance.
    package static func isolationLine(genetic: Matrix, physical: [[Double]]) -> RegressionLine? {
        var x: [Double] = [], y: [Double] = []
        for j in physical.indices {
            for i in 0..<j where genetic[i, j].isFinite && physical[i][j].isFinite && physical[i][j] > 0 {
                x.append(physical[i][j])
                y.append(genetic[i, j])
            }
        }
        return x.count < 3 ? nil : RegressionLine(leastSquaresOf: y, on: x)
    }

    /// Log ratios of genetic distances to their reference.
    ///
    /// - Parameters:
    ///   - genetic: The edges' genetic distances.
    ///   - physical: Their physical distances, `nil` where unusable.
    ///   - line: The expected genetic distance, or `nil` to compare with the mean edge.
    /// - Returns: One value per edge, centred on 0 against a line; `nil` for edges left out.
    package static func contortions(genetic: [Double], physical: [Double?], line: RegressionLine?) -> [Double?] {
        var ratios = [Double?](repeating: nil, count: genetic.count)
        let usable = genetic.indices.filter { genetic[$0].isFinite && genetic[$0] > 0 && physical[$0] != nil }
        guard !usable.isEmpty else { return ratios }
        func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(values.count) }
        if let line {
            for i in usable {
                let expected = line.value(at: physical[i] ?? .nan)
                if expected > 0 { ratios[i] = log(genetic[i] / expected) }
            }
            let centre = mean(ratios.compactMap { $0 })
            return ratios.map { $0.map { $0 - centre } }
        }
        let meanGenetic = mean(usable.map { genetic[$0] })
        let meanPhysical = mean(usable.compactMap { physical[$0] })
        for i in usable { ratios[i] = log((genetic[i] / meanGenetic) / ((physical[i] ?? .nan) / meanPhysical)) }
        return ratios
    }
}

extension Graph {

    /// A matrix among the nodes, reordered to match them.
    ///
    /// - Parameter matrix: A square matrix, named by node or in node order.
    /// - Returns: Its values in node order, or `nil` if it is the wrong size.
    package func nodeOrdered(_ matrix: Matrix) -> [[Double]]? {
        matrix.values(inOrderOf: nodes.map(\.name))
    }
}
