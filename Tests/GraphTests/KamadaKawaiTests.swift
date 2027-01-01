//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KamadaKawaiTests.swift
//  Graph
//
//  The layouts are checked by what the method promises: springs at rest, energy that only falls, and components that
//  stay apart. The layouts R made (layout_fixtures.json) are a comparison, by energy.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import simd
import Testing
@testable import Graph

struct KamadaKawaiTests {

    private struct LayoutFixture: Decodable {
        struct Link: Decodable {
            let from: String
            let to: String
            let weight: Double?
        }
        let nodes: [String]
        let edges: [Link]
        let weighting: String
        let x: [Double]
        let y: [Double]

        var graph: Graph { KamadaKawaiTests.makeGraph(nodes, edges.map { ($0.from, $0.to, $0.weight ?? 1) }) }
        var weights: KamadaKawaiWeighting {
            switch weighting {
            case "unweighted": .unweighted
            case "edgeWeights": .edgeWeights
            default: .flooredEdgeWeights()
            }
        }
    }

    private func fixture(_ name: String) throws -> LayoutFixture {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/layout_fixtures.json")
        return try #require(try JSONDecoder().decode([String: LayoutFixture].self, from: Data(contentsOf: url))[name])
    }

    private static func makeGraph(_ names: [String], _ links: [(String, String, Double)]) -> Graph {
        let nodes = names.map { Node(name: $0, size: 1) }
        let byName = Dictionary(uniqueKeysWithValues: nodes.map { ($0.name, $0) })
        return Graph(nodes: nodes,
                     edges: links.map { Edge(fromNode: byName[$0.0]!, toNode: byName[$0.1]!, weight: $0.2) })
    }

    /// Distances that fit on a page are reproduced exactly.
    @Test func aTriangleGetsItsOwnSides() throws {
        let graph = Self.makeGraph(["a", "b", "c"], [("a", "b", 3), ("b", "c", 4), ("a", "c", 5)])
        let p = try graph.kamadaKawaiLayout(weighting: .edgeWeights)
        #expect(abs(distance(p[0], p[1]) - 3) < 1e-4)
        #expect(abs(distance(p[1], p[2]) - 4) < 1e-4)
        #expect(abs(distance(p[0], p[2]) - 5) < 1e-4)
    }

    @Test(arguments: ["ring", "split", "arapat", "cornus"])
    func everyMoveLowersTheEnergy(_ name: String) throws {
        let fixture = try fixture(name)
        var solver = try KamadaKawaiSolver(graph: fixture.graph, weighting: fixture.weights, maxIterations: 100_000)
        var last = solver.energy
        while solver.step() {
            let energy = solver.energy
            #expect(energy <= last + 1e-9)
            last = energy
        }
        #expect(solver.isFinished && solver.iteration < 100_000)
        #expect(solver.maxDelta < 1e-4)

        // The gradient is the slope of the energy, found here by moving a node a little each way.
        for node in 0..<min(solver.nodeCount, 5) {
            let place = solver.position(node), h = 1e-4
            for axis in [SIMD2(h, 0), SIMD2(0, h)] {
                var up = solver, down = solver
                up.move(node, to: place + axis)
                down.move(node, to: place - axis)
                #expect(abs(up.energy - down.energy) / (2 * h) < 1e-4)
                #expect(up.energy >= last - 1e-9 && down.energy >= last - 1e-9)
            }
        }
    }

    /// R's coordinates have their own scale, so they are compared at the scale that suits them best.
    @Test(arguments: [("ring", 1.001), ("cornus", 1.001), ("arapat", 1.25)])
    func energyIsComparableToR(_ name: String, _ ratio: Double) throws {
        let fixture = try fixture(name)
        var solver = try KamadaKawaiSolver(graph: fixture.graph, weighting: fixture.weights, maxIterations: 100_000)
        solver.run()
        let theirs = zip(fixture.x, fixture.y).map { SIMD2($0, $1) }
        var cross = 0.0, square = 0.0
        for i in theirs.indices {
            for j in 0..<i where solver.idealLength(i, j).isFinite {
                let strain = distance(theirs[i], theirs[j]) / solver.idealLength(i, j)
                cross += strain
                square += strain * strain
            }
        }
        let scaled = try KamadaKawaiSolver(graph: fixture.graph, weighting: fixture.weights,
                                           initial: theirs.map { $0 * (cross / square) })
        #expect(solver.energy <= scaled.energy * ratio)
    }

    /// With no springs between them, components neither overlap nor drift.
    @Test func componentsStayApart() throws {
        let fixture = try fixture("arapat")
        let graph = fixture.graph
        let membership = graph.componentMembership()
        #expect(Set(membership).count == 4)
        var solver = try KamadaKawaiSolver(graph: graph, maxIterations: 100_000)
        func boxes() -> [(low: SIMD2<Double>, high: SIMD2<Double>)] {
            Set(membership).sorted().map { component in
                let points = membership.indices.filter { membership[$0] == component }.map(solver.position)
                return (points.reduce(points[0]) { simd.min($0, $1) }, points.reduce(points[0]) { simd.max($0, $1) })
            }
        }
        let before = boxes()
        solver.run()
        let after = boxes()
        for i in after.indices {
            for j in 0..<i {
                let apart = after[i].low.x > after[j].high.x || after[j].low.x > after[i].high.x
                    || after[i].low.y > after[j].high.y || after[j].low.y > after[i].high.y
                #expect(apart, "components \(j) and \(i)")
            }
            let width = max(reduce_max(before[i].high - before[i].low), 1)
            #expect(distance((after[i].low + after[i].high) / 2, (before[i].low + before[i].high) / 2) < width)
        }
        // At rest it stays there, whatever moves it is allowed.
        let rest = solver.positions
        solver.extendBudget(10_000)
        solver.run()
        #expect(zip(rest, solver.positions).allSatisfy { distance($0, $1) < 1e-3 })
    }

    @Test func nodesAtOnePointSeparate() throws {
        let graph = Self.makeGraph(["a", "b", "c"], [("a", "b", 1), ("b", "c", 1), ("a", "c", 1)])
        let p = try graph.kamadaKawaiLayout(weighting: .unweighted, initial: Array(repeating: .zero, count: 3))
        #expect(abs(distance(p[0], p[1]) - 1) < 1e-4 && abs(distance(p[1], p[2]) - 1) < 1e-4)
    }

    @Test func aHeldNodeStaysAndTheRestFollow() throws {
        let graph = Self.makeGraph(["a", "b", "c"], [("a", "b", 1), ("b", "c", 1)])
        var solver = try KamadaKawaiSolver(graph: graph, weighting: .unweighted)
        solver.run()
        solver.fixedPositions[0] = SIMD2(20, 5)
        solver.extendBudget()
        solver.run()
        #expect(solver.position(0) == SIMD2(20, 5))
        #expect(abs(distance(solver.position(0), solver.position(1)) - 1) < 1e-3)
        #expect(abs(distance(solver.position(0), solver.position(2)) - 2) < 1e-3)
    }

    @Test func budgetsAndUnusableWeights() throws {
        let ring = try fixture("ring").graph
        var solver = try KamadaKawaiSolver(graph: ring, maxIterations: 3)
        solver.run()
        #expect(solver.iteration == 3 && solver.isFinished)
        solver.extendBudget(2)
        solver.run()
        #expect(solver.iteration == 5)

        let zero = Self.makeGraph(["a", "b"], [("a", "b", 0)])
        #expect(throws: KamadaKawaiError.nonPositiveWeight(0)) { try zero.kamadaKawaiLayout(weighting: .edgeWeights) }
        #expect(try Self.makeGraph([], []).kamadaKawaiLayout().isEmpty)
        #expect(try Self.makeGraph(["a"], []).kamadaKawaiLayout() == [.zero])
    }

    @MainActor @Test func theOrchestratorRunsItToRest() {
        let orchestrator = LayoutOrchestrator(graph: .lophoGraph)
        while !orchestrator.isSettled, orchestrator.iteration < 600 { orchestrator.step() }
        #expect(orchestrator.isSettled && orchestrator.settleOutcome == .atRest)
    }
}
