//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KamadaKawai.swift
//  Graph
//
//  REDO FROM FIRST PRINCIPLES. This is a stub: it lays nothing out.
//
//  The code that was here followed igraph's source, so it was removed. Write it again from the published algorithm
//  (Kamada & Kawai 1989, Information Processing Letters 31: 7–15) and this package's own tools. Don't read or copy
//  igraph's source, or the version of this file in the git history.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The place of a Kamada–Kawai layout, which isn't implemented.
///
/// The nodes stay evenly spaced around a circle, in the graph's order, except where one is moved by hand. It is
/// finished from the start.
public struct KamadaKawaiSolver: Sendable {
    /// The number of nodes.
    public let nodeCount: Int
    /// The moves made: always 0.
    public let iteration = 0
    /// How far the layout is from equilibrium: always 0, as nothing is computed.
    public let maxDelta = 0.0
    /// The distance the last move covered: always 0.
    public let lastMoveDistance = 0.0
    /// Whether there is nothing left to do: always `true`.
    public let isFinished = true
    /// Nodes held in place, by index. They have no effect yet.
    public var fixedPositions: [Int: SIMD2<Double>] = [:]
    /// The nodes' positions, in the graph's order.
    public private(set) var positions: [SIMD2<Double>]

    /// Places the nodes around a circle.
    ///
    /// - Parameters:
    ///   - graph: The graph.
    ///   - weighting: How edge weights are to become distances, which isn't used yet.
    ///   - initial: Starting positions, one for each node (default `nil`, a circle).
    ///   - maxIterations: The moves allowed, which isn't used yet.
    /// - Throws: Nothing yet. ``KamadaKawaiError`` is for edge lengths that aren't positive.
    public init(graph: Graph,
                weighting: KamadaKawaiWeighting = .flooredEdgeWeights(),
                initial: [SIMD2<Double>]? = nil,
                maxIterations: Int? = nil) throws {
        let n = graph.nodes.count
        nodeCount = n
        if let initial, initial.count == n {
            positions = initial
        } else {
            // Neighbors on the circle are about one unit apart.
            let radius = Double(n) / (2 * .pi)
            positions = (0..<n).map { i in
                let angle = 2 * .pi * Double(i) / Double(n)
                return SIMD2(radius * cos(angle), radius * sin(angle))
            }
        }
    }

    /// A node's position.
    ///
    /// - Parameter node: Its index.
    /// - Returns: The position.
    public func position(_ node: Int) -> SIMD2<Double> { positions[node] }

    /// The distance the layout would give two nodes: always 1.
    ///
    /// - Parameters:
    ///   - i: One node's index.
    ///   - j: The other's.
    /// - Returns: 1.
    public func idealLength(_ i: Int, _ j: Int) -> Double { 1 }

    /// Does nothing.
    ///
    /// - Returns: `false`, as no node was moved.
    public mutating func step() -> Bool { false }

    /// Does nothing.
    public mutating func run() {}

    /// Moves one node, leaving the others where they are.
    ///
    /// - Parameters:
    ///   - node: Its index.
    ///   - position: Where to put it.
    public mutating func move(_ node: Int, to position: SIMD2<Double>) { positions[node] = position }

    /// Does nothing.
    ///
    /// - Parameter moves: The moves to add (default `nil`).
    public mutating func extendBudget(_ moves: Int? = nil) {}
}

public extension Graph {

    /// The place of a Kamada–Kawai layout, which isn't implemented: the nodes are around a circle.
    ///
    /// - Parameters:
    ///   - weighting: How edge weights are to become distances, which isn't used yet.
    ///   - initial: Starting positions, which are returned as they are (default `nil`, a circle).
    ///   - maxIterations: The moves allowed, which isn't used yet.
    /// - Returns: A position for each node, in the graph's order.
    /// - Throws: Nothing yet.
    func kamadaKawaiLayout(weighting: KamadaKawaiWeighting = .flooredEdgeWeights(),
                           initial: [SIMD2<Double>]? = nil,
                           maxIterations: Int? = nil) throws -> [SIMD2<Double>] {
        try KamadaKawaiSolver(graph: self, weighting: weighting, initial: initial,
                              maxIterations: maxIterations).positions
    }
}
