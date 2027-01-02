//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphPlotTests.swift
//  PresentationZenTests
//
//  Graphs laid out by their connections.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Testing
@testable import PresentationZen

@Suite("Graph plot")
struct GraphPlotTests {

    private func plot(_ graph: GraphSnapshot, size: String? = nil) throws -> (network: ResultNetwork, notes: [String]) {
        let result = try GraphPlotCapability.perform(
            graph, CapabilityArguments(values: size.map { ["size": .text($0)] } ?? [:]),
            context: CapabilityContext(datasetName: "g")).result
        guard case .network(let network)? = result.blocks.first else { throw RequestProblem("no network") }
        return (network, result.notes.map(\.text))
    }

    /// A path of nodes, without coordinates, whose edges have the weights given.
    private func path(_ weights: [Double]) -> GraphSnapshot {
        let nodes = (0...weights.count).map {
            GraphSnapshot.NodeRecord(name: "n\($0)", size: 1, continuousAttributes: $0 == 0 ? [:] : ["He": Double($0)])
        }
        return GraphSnapshot(nodes: nodes, edges: weights.indices.map {
            GraphSnapshot.EdgeRecord(fromNode: nodes[$0].id, toNode: nodes[$0 + 1].id, weight: weights[$0])
        })
    }

    /// A quarter of the median weight, 1.5, is added to each edge.
    @Test func distancesFollowTheEdges() throws {
        let nodes = try plot(path([1, 2])).network.nodes
        func length(_ a: Int, _ b: Int) -> Double { hypot(nodes[a].x - nodes[b].x, nodes[a].y - nodes[b].y) }
        #expect(abs(length(1, 2) / length(0, 1) - 2.375 / 1.375) < 0.01
                && abs(length(0, 2) / length(0, 1) - 3.75 / 1.375) < 0.01)
    }

    @Test func sizesAndMissingOnes() throws {
        let (network, notes) = try plot(path([1, 1]), size: "He")
        #expect(network.nodes.map(\.size) == [nil, 1, 2] && network.sizeName == "He" && network.edges.count == 2)
        #expect(notes == ["Drawn pale because they have no He: n0."])
    }

    @Test func aWeightOfZeroCountsEveryEdgeAlike() throws {
        let (network, notes) = try plot(path([0, 0]))
        #expect(network.nodes.allSatisfy { $0.x.isFinite && $0.y.isFinite } && notes.count == 1)
    }

    @Test func partsKeepTheirShapesAndDontOverlap() {
        // An upright line of three, and two pairs.
        let points: [SIMD2<Double>] = [[0, 0], [0, 4], [0, 8], [50, 0], [50, 2], [90, 9], [91, 9]]
        let packed = ComponentPacking.pack(points, parts: [[0, 1, 2], [3, 4], [5, 6]])
        func length(_ a: Int, _ b: Int) -> Double {
            let d = packed[a] - packed[b]
            return (d * d).sum().squareRoot()
        }
        #expect(abs(length(0, 2) - 8) < 1e-9 && abs(length(3, 4) - 2) < 1e-9 && abs(length(5, 6) - 1) < 1e-9)
        #expect(abs(packed[0].y - packed[2].y) < 1e-9)
        for a in 0...2 { for b in 3...6 { #expect(length(a, b) > 0.9) } }
        #expect((packed.map(\.x).max() ?? 0) < 12)
    }

    @Test func nodesFillTheSpaceWithoutStretching() {
        let places = ResultNetworkView.places([.init("a", x: 0, y: 0), .init("b", x: 2, y: 1)],
                                              in: CGSize(width: 468, height: 568))
        #expect(places == [CGPoint(x: 24, y: 389), CGPoint(x: 444, y: 179)])
        #expect(ResultNetworkView.places([.init("a", x: 3, y: 3)], in: CGSize(width: 100, height: 60))
                == [CGPoint(x: 50, y: 30)])
    }
}
