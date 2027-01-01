//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphPaths.swift
//  Graph
//
//  The shortest path between every connected pair of nodes, with its length in genetic and physical
//  distance: a port of gstudio's to_sf(what = "paths"), without the map geometry.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The shortest path between every connected pair of a graph's nodes.
public struct GraphPaths: Sendable, Hashable {

    /// One path per unordered pair, in node order. Pairs in different components have none.
    public let paths: [GraphPath]

    /// The isolation-by-graph-distance line that ``GraphPath/contortion`` is measured against, or `nil` if fewer than
    /// three pairs have a distance.
    public let line: RegressionLine?

    /// Finds the paths. Where two paths tie for shortest, one is given.
    ///
    /// - Parameters:
    ///   - graph: An undirected graph whose edge weights are genetic distances.
    ///   - distances: Physical distances among the nodes, matched as in ``EdgeContortions``; or `nil` (the default)
    ///     for paths alone.
    /// - Returns: `nil` if the distances don't cover the nodes.
    public init?(graph: Graph, distances: Matrix? = nil) {
        let names = graph.nodes.map(\.name)
        var physical: [[Double]]?
        if let distances {
            physical = graph.nodeOrdered(distances)
            guard physical != nil else { return nil }
        }
        let neighbours = graph.neighbourLists()
        var found: [(nodes: [String], genetic: Double, distance: Double?)] = []
        for source in names.indices {
            let (lengths, previous) = graph.shortestPaths(from: source, neighbours: neighbours)
            for target in names.indices where target > source && lengths[target].isFinite {
                var nodes = [target]
                while let last = nodes.last, let before = previous[last] { nodes.append(before) }
                let distance = physical?[source][target]
                found.append((nodes.reversed().map { names[$0] }, lengths[target],
                              distance.flatMap { $0.isFinite ? $0 : nil }))
            }
        }
        let usable = found.map { path in path.distance.flatMap { $0 > 0 && path.genetic > 0 ? $0 : nil } }
        let pairs = zip(found, usable).compactMap { path, distance in distance.map { (path.genetic, $0) } }
        let line = pairs.count < 3 ? nil : RegressionLine(leastSquaresOf: pairs.map(\.0), on: pairs.map(\.1))
        let contortions = line == nil ? [Double?](repeating: nil, count: found.count)
            : EdgeContortions.contortions(genetic: found.map(\.genetic), physical: usable, line: line)
        self.line = line
        paths = zip(found, contortions).map {
            GraphPath(nodes: $0.nodes, geneticDistance: $0.genetic, distance: $0.distance, contortion: $1)
        }
    }
}
