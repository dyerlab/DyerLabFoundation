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
//  Kamada & Kawai's (1989, Information Processing Letters 31: 7–15) layout, written from the energy they define. A
//  spring joins every two nodes that a path joins, with the length of the shortest path d between them and stiffness
//  1/d², so the layout minimizes
//
//      E = Σ (|p_i − p_j| − d_ij)² / 2d_ij²
//
//  One node moves at a time, the one with the largest gradient, by Newton's method in its two coordinates. Two things
//  are added here, as Newton's method alone can go uphill: the Hessian is made positive definite, and the step is
//  halved until the energy falls. So the energy never rises, and there is no velocity, so nothing can drift.
//
//  The paper takes a connected graph. Here nodes with no path between them have no spring, so each component finds its
//  own layout. They start on circles side by side, which keeps them apart.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import simd

/// A Kamada–Kawai layout: distances on the page as near as possible to those along the graph's shortest paths.
///
/// ```swift
/// var solver = try KamadaKawaiSolver(graph: graph)
/// while solver.step() { draw(solver.positions) }
/// ```
///
/// The result depends only on the graph and the starting positions. It is a minimum of the energy, but not always the
/// lowest one.
public struct KamadaKawaiSolver: Sendable {

    /// The moves allowed for each node unless a budget is given.
    private static let movesPerNode = 50
    /// The layout is at rest once moving any node by the mean ideal length would change the energy by less than this.
    private static let tolerance = 1e-6

    /// The number of nodes.
    public let nodeCount: Int
    /// The moves made.
    public private(set) var iteration = 0
    /// The distance the last move covered.
    public private(set) var lastMoveDistance = 0.0
    /// The nodes' positions, in the graph's order.
    public private(set) var positions: [SIMD2<Double>]
    /// Nodes held in place, by index, and where.
    public var fixedPositions: [Int: SIMD2<Double>] = [:] {
        didSet {
            for (node, position) in fixedPositions where positions[node] != position { move(node, to: position) }
        }
    }

    /// The shortest path between each two nodes, row by row; infinite if there is none.
    private let lengths: [Double]
    /// The mean length of the springs, which makes the tolerance independent of the graph's units.
    private let meanLength: Double
    /// The energy's gradient for each node.
    private var gradients: [SIMD2<Double>]
    private var budget: Int

    /// Prepares a layout.
    ///
    /// - Parameters:
    ///   - graph: The graph, whose edges are taken as undirected.
    ///   - weighting: How edge weights become lengths (default ``KamadaKawaiWeighting/flooredEdgeWeights(medianFraction:)``).
    ///   - initial: Starting positions, one for each node (default `nil`, a circle for each component, side by side).
    ///   - maxIterations: The moves allowed (default `nil`, 50 for each node).
    /// - Throws: ``KamadaKawaiError/nonPositiveWeight(_:)`` if an edge's length isn't a positive number.
    public init(graph: Graph,
                weighting: KamadaKawaiWeighting = .flooredEdgeWeights(),
                initial: [SIMD2<Double>]? = nil,
                maxIterations: Int? = nil) throws {
        let n = graph.nodes.count
        let neighbours = try weighting.lengths(graph.neighbourLists())
        lengths = neighbours.indices.flatMap { graph.shortestPaths(from: $0, neighbours: neighbours).distances }
        nodeCount = n
        budget = maxIterations ?? Self.movesPerNode * n
        let springs = lengths.filter { $0 > 0 && $0.isFinite }
        meanLength = springs.isEmpty ? 1 : springs.reduce(0, +) / Double(springs.count)
        if let initial, initial.count == n {
            positions = initial
        } else {
            positions = Self.circles(components: graph.componentMembership(), lengths: lengths, gap: meanLength)
        }
        gradients = []
        gradients = (0..<n).map { gradient(of: $0) }
    }

    /// How far the layout is from equilibrium: the largest gradient of any node that is free to move.
    public var maxDelta: Double { steepest()?.size ?? 0 }

    /// Whether there is nothing left to do: the layout is at rest, or has used its moves.
    public var isFinished: Bool { iteration >= budget || maxDelta * meanLength < Self.tolerance }

    /// The energy of the layout, which every move lowers.
    public var energy: Double { (0..<nodeCount).reduce(0) { $0 + energy(of: $1, at: positions[$1]) } / 2 }

    /// A node's position.
    ///
    /// - Parameter node: Its index.
    /// - Returns: The position.
    public func position(_ node: Int) -> SIMD2<Double> { positions[node] }

    /// The distance the layout would give two nodes: the length of the shortest path between them.
    ///
    /// - Parameters:
    ///   - i: One node's index.
    ///   - j: The other's.
    /// - Returns: The length, or `.infinity` if no path joins them.
    public func idealLength(_ i: Int, _ j: Int) -> Double { lengths[i * nodeCount + j] }

    /// Moves the node that is farthest from equilibrium.
    ///
    /// - Returns: `false` if no node was moved, as the layout is finished.
    @discardableResult
    public mutating func step() -> Bool {
        lastMoveDistance = 0
        guard iteration < budget, let (node, size) = steepest(), size * meanLength >= Self.tolerance else { return false }
        let start = positions[node]
        var change = newtonStep(for: node)
        let before = energy(of: node, at: start)
        while energy(of: node, at: start + change) >= before {
            change /= 2
            // Rounding hides any fall in energy this close to the minimum, so the layout is as good as at rest.
            guard length(change) > 1e-12 * meanLength else { budget = iteration; return false }
        }
        move(node, to: start + change)
        lastMoveDistance = length(change)
        iteration += 1
        return true
    }

    /// Moves nodes until the layout is at rest or has used its moves.
    public mutating func run() {
        while step() {}
    }

    /// Moves one node, leaving the others where they are.
    ///
    /// - Parameters:
    ///   - node: Its index.
    ///   - position: Where to put it.
    public mutating func move(_ node: Int, to position: SIMD2<Double>) {
        // Only this node's springs change, so the others' gradients need one term replaced each.
        for other in 0..<nodeCount where other != node { gradients[other] -= pull(on: other, from: node) }
        positions[node] = position
        for other in 0..<nodeCount where other != node { gradients[other] += pull(on: other, from: node) }
        gradients[node] = gradient(of: node)
    }

    /// Allows more moves from here.
    ///
    /// - Parameter moves: The moves to allow (default `nil`, 50 for each node).
    public mutating func extendBudget(_ moves: Int? = nil) {
        budget = iteration + (moves ?? Self.movesPerNode * nodeCount)
        // Clears the rounding that replacing terms has gathered.
        gradients = (0..<nodeCount).map { gradient(of: $0) }
    }

    // MARK: - Energy

    /// The free node with the largest gradient, the first if several tie.
    private func steepest() -> (node: Int, size: Double)? {
        var best: (node: Int, size: Double)?
        for node in 0..<nodeCount where fixedPositions[node] == nil {
            let size = length(gradients[node])
            if size > (best?.size ?? -1) { best = (node, size) }
        }
        return best
    }

    /// The direction from one node to another, and how far apart they are. Nodes at the same point are given a
    /// direction from their numbers, opposite for the two, so that they separate.
    private func offset(_ node: Int, at position: SIMD2<Double>, from other: Int) -> (unit: SIMD2<Double>, distance: Double) {
        let difference = position - positions[other]
        let distance = length(difference)
        if distance > 0 { return (difference / distance, distance) }
        let angle = Double(min(node, other) * nodeCount + max(node, other))
        return (SIMD2(cos(angle), sin(angle)) * (node < other ? 1 : -1), 0)
    }

    /// One spring's part of a node's gradient; zero without a path.
    private func pull(on node: Int, from other: Int) -> SIMD2<Double> {
        let ideal = idealLength(node, other)
        guard ideal.isFinite, ideal > 0 else { return .zero }
        let (unit, distance) = offset(node, at: positions[node], from: other)
        return unit * ((distance - ideal) / (ideal * ideal))
    }

    private func gradient(of node: Int) -> SIMD2<Double> {
        (0..<nodeCount).reduce(.zero) { $1 == node ? $0 : $0 + pull(on: node, from: $1) }
    }

    /// The energy of a node's springs if it were somewhere.
    private func energy(of node: Int, at position: SIMD2<Double>) -> Double {
        (0..<nodeCount).reduce(0) { total, other in
            let ideal = idealLength(node, other)
            guard other != node, ideal.isFinite, ideal > 0 else { return total }
            let strain = length(position - positions[other]) / ideal - 1
            return total + strain * strain / 2
        }
    }

    /// The move Newton's method makes from the energy's second derivatives, always downhill.
    private func newtonStep(for node: Int) -> SIMD2<Double> {
        // For one spring the second derivative is k along it, and k(1 − d/r) across it.
        var xx = 0.0, yy = 0.0, xy = 0.0, stiffness = 0.0
        for other in 0..<nodeCount where other != node {
            let ideal = idealLength(node, other)
            guard ideal.isFinite, ideal > 0 else { continue }
            let (unit, distance) = offset(node, at: positions[node], from: other)
            let k = 1 / (ideal * ideal)
            let across = k * (1 - ideal / max(distance, 1e-9 * ideal))
            xx += k * unit.x * unit.x + across * unit.y * unit.y
            yy += k * unit.y * unit.y + across * unit.x * unit.x
            xy += (k - across) * unit.x * unit.y
            stiffness += k
        }
        // Along each principal axis, the size of the curvature is used, and never much less than the springs'.
        let angle = atan2(2 * xy, xx - yy) / 2
        let axis = SIMD2(cos(angle), sin(angle)), other = SIMD2(-axis.y, axis.x)
        let mean = (xx + yy) / 2, spread = hypot((xx - yy) / 2, xy)
        let first = max(abs(mean + spread), 1e-3 * stiffness), second = max(abs(mean - spread), 1e-3 * stiffness)
        let gradient = gradients[node]
        return -(axis * (dot(gradient, axis) / first) + other * (dot(gradient, other) / second))
    }

    // MARK: - Start

    /// A circle for each component, as wide as its longest path, in rows with the widest first.
    private static func circles(components: [Int], lengths: [Double], gap: Double) -> [SIMD2<Double>] {
        let n = components.count
        let members = Dictionary(grouping: 0..<n) { components[$0] }.values
            .map { nodes in
                (nodes: nodes, width: nodes.reduce(0) { widest, i in
                    nodes.reduce(widest) { max($0, lengths[i * n + $1]) }
                })
            }
            .sorted { ($0.width, $1.nodes[0]) > ($1.width, $0.nodes[0]) }
        let area = members.reduce(0) { $0 + ($1.width + gap) * ($1.width + gap) }
        let rowWidth = max(area.squareRoot(), members.first.map { $0.width + gap } ?? 0) * (1 + 1e-9)

        var positions = [SIMD2<Double>](repeating: .zero, count: n)
        var corner = SIMD2<Double>.zero, rowHeight = 0.0, extent = SIMD2<Double>.zero
        for (nodes, width) in members {
            let side = width + gap
            if corner.x + side > rowWidth {
                corner = SIMD2(0, corner.y + rowHeight)
                rowHeight = 0
            }
            let center = corner + SIMD2(repeating: side / 2)
            for (place, node) in nodes.enumerated() {
                let angle = 2 * .pi * Double(place) / Double(nodes.count)
                positions[node] = center + SIMD2(cos(angle), sin(angle)) * (width / 2)
            }
            corner.x += side
            rowHeight = max(rowHeight, side)
            extent = SIMD2(max(extent.x, corner.x), max(extent.y, corner.y + rowHeight))
        }
        return positions.map { $0 - extent / 2 }
    }
}

public extension Graph {

    /// A Kamada–Kawai layout, run to rest or to its last move.
    ///
    /// - Parameters:
    ///   - weighting: How edge weights become lengths (default ``KamadaKawaiWeighting/flooredEdgeWeights(medianFraction:)``).
    ///   - initial: Starting positions, one for each node (default `nil`, a circle for each component, side by side).
    ///   - maxIterations: The moves allowed (default `nil`, 50 for each node).
    /// - Returns: A position for each node, in the graph's order.
    /// - Throws: ``KamadaKawaiError/nonPositiveWeight(_:)`` if an edge's length isn't a positive number.
    func kamadaKawaiLayout(weighting: KamadaKawaiWeighting = .flooredEdgeWeights(),
                           initial: [SIMD2<Double>]? = nil,
                           maxIterations: Int? = nil) throws -> [SIMD2<Double>] {
        var solver = try KamadaKawaiSolver(graph: self, weighting: weighting, initial: initial,
                                           maxIterations: maxIterations)
        solver.run()
        return solver.positions
    }
}
