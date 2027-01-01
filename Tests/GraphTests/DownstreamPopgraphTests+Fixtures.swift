//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DownstreamPopgraphTests+Fixtures.swift
//  GraphTests
//
//  What the tests read from R’s fixtures, and the helpers that compare with it.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
import Foundation
@testable import Graph

extension DownstreamPopgraphTests {

    static let fixtureTolerance = 1e-9

    struct FEdge: Decodable { let from: String; let to: String; let weight: Double? }

    struct FDirEdge: Decodable {
        let from: String
        let to: String
        let wAway: Double
        let wTo: Double
        let delta: Double
    }

    struct FAsymWeight: Decodable {
        let from: String; let to: String
        let pij: Double; let pji: Double; let cGD: Double
        let dij: Double; let dji: Double; let delta: Double
    }

    struct FGraphAsym: Decodable { let bandwidth: [String: Double?]; let edges: [FDirEdge] }

    struct FAsymPopgraph: Decodable {
        let edges: [FEdge]; let edgeCount: Int; let weightSum: Double
    }

    struct FRealDataset: Decodable {
        let nodes: [String]
        let edges: [FEdge]
        let graphAsymmetries: FGraphAsym
        let asymmetricWeights: [FAsymWeight]
        let asymmetricPopgraph: FAsymPopgraph
    }

    struct FTestCongruence: Decodable {
        let estimate: Double
        let statistic: Double
        let df: Int
        let pValue: Double
    }

    struct FCongruence: Decodable {
        let graph1Edges: [FEdge]; let graph2Edges: [FEdge]
        let graph1Nodes: [String]; let graph2Nodes: [String]
        let topologyNodes: [String]; let topologyEdges: [FEdge]
        let topologyNodeCount: Int; let topologyEdgeCount: Int
        let testCongruence: FTestCongruence
    }

    struct FOpsMinus: Decodable {
        let e1Nodes: [String]; let e1Edges: [FEdge]
        let e2Nodes: [String]; let e2Edges: [FEdge]
        let resultNodes: [String]; let resultEdges: [FEdge]
        let resultNodeCount: Int; let resultEdgeCount: Int
    }

    struct FSmallGraphAsym: Decodable {
        let nodes: [String]; let edges: [FEdge]
        let graphAsymmetries: FGraphAsym?
        let graphAsymmetriesFlat: FGraphAsym?
        let graphAsymmetriesGamma: FGraphAsym?
        let bandwidth: Double?
        let asymmetricWeights: [FAsymWeight]?
        let asymmetricPopgraph: FAsymPopgraph?
    }

    struct FSmall: Decodable {
        let triangle: FSmallGraphAsym
        let quad: FSmallGraphAsym
        let isolated: FSmallGraphAsym
        let underflow: FSmallGraphAsym
        let hub: FSmallGraphAsym
        let congruence: FCongruence
        let opsMinus: FOpsMinus
    }

    func fixtureURL(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
    }

    func loadReal() throws -> [String: FRealDataset] {
        try JSONDecoder.fixtures.decode([String: FRealDataset].self,
                                 from: Data(contentsOf: fixtureURL("downstream_real.json")))
    }

    func loadSmall() throws -> FSmall {
        try JSONDecoder.fixtures.decode(FSmall.self,
                                 from: Data(contentsOf: fixtureURL("downstream_small.json")))
    }

    /// Builds a `Graph` with nodes in `nodeNames` order and one undirected edge per
    /// entry of `edges`, preserving list order and `from → to` orientation — the
    /// same construction the R fixture generator uses, so edge iteration lines up.
    func buildGraph(nodeNames: [String], edges: [FEdge]) -> Graph {
        let nodes = nodeNames.map { Node(name: $0, size: 1.0) }
        let byName = Dictionary(uniqueKeysWithValues: nodes.map { ($0.name, $0) })
        let graphEdges = edges.compactMap { edge -> Edge? in
            guard let a = byName[edge.from], let b = byName[edge.to] else { return nil }
            return Edge(fromNode: a, toNode: b, weight: edge.weight ?? 1.0)
        }
        return Graph(nodes: nodes, edges: graphEdges)
    }

    /// Canonical unordered key for an edge, orientation-independent.
    func key(_ a: String, _ b: String) -> String {
        a < b ? "\(a)\u{1}\(b)" : "\(b)\u{1}\(a)"
    }

    // MARK: - graph_asymmetries

    func assertGraphAsymmetriesMatch(_ graph: Graph, _ fixture: FGraphAsym?,
                                             bandwidth: GraphBandwidth = .local, scale: Double = 1.0,
                                             label: String, tolerance: Double = Self.fixtureTolerance) throws {
        let fixture = try #require(fixture, "\(label): missing fixture")
        let result = try #require(GraphAsymmetries(graph: graph, bandwidth: bandwidth, scale: scale),
                                  "\(label): GraphAsymmetries returned nil")

        #expect(result.bandwidth.count == fixture.bandwidth.count, "\(label): bandwidth node count")
        for (name, expected) in fixture.bandwidth {
            let actual = try #require(result.bandwidth[name], "\(label): missing bandwidth for \(name)")
            // R NA (isolated node) / Inf (flat kernel) arrive as JSON null.
            guard let expected else {
                #expect(!actual.isFinite, "\(label) bandwidth[\(name)]: \(actual) vs R NA/Inf")
                continue
            }
            #expect(abs(actual - expected) < tolerance, "\(label) bandwidth[\(name)]: \(actual) vs \(expected)")
        }

        // Compare per directed orientation, keyed by unordered pair.
        var expectedByPair: [String: (away: Double, to: Double, delta: Double, from: String)] = [:]
        for e in fixture.edges {
            expectedByPair[key(e.from, e.to)] = (e.wAway, e.wTo, e.delta, e.from)
        }
        #expect(result.edges.count == fixture.edges.count, "\(label): directional edge count")
        for edge in result.edges {
            let exp = try #require(expectedByPair[key(edge.from, edge.to)],
                                   "\(label): unexpected edge \(edge.from)-\(edge.to)")
            // Align orientation: if the fixture's `from` differs, swap away/to.
            let (expAway, expTo) = exp.from == edge.from ? (exp.away, exp.to) : (exp.to, exp.away)
            #expect(abs(edge.wAway - expAway) < tolerance,
                    "\(label) \(edge.from)->\(edge.to) w_away: \(edge.wAway) vs \(expAway)")
            #expect(abs(edge.wTo - expTo) < tolerance,
                    "\(label) \(edge.from)->\(edge.to) w_to: \(edge.wTo) vs \(expTo)")
        }
    }

    // MARK: - asymmetric_weights

    func assertAsymmetricWeightsMatch(_ graph: Graph, _ fixture: [FAsymWeight], label: String) {
        let result = AsymmetricWeights(graph: graph)
        #expect(result.count == fixture.count, "\(label): row count")

        var expectedByPair: [String: FAsymWeight] = [:]
        for w in fixture { expectedByPair[key(w.from, w.to)] = w }

        for w in result {
            guard let exp = expectedByPair[key(w.from, w.to)] else {
                Issue.record("\(label): unexpected edge \(w.from)-\(w.to)")
                continue
            }
            let sameOrientation = exp.from == w.from
            let (expPij, expPji) = sameOrientation ? (exp.pij, exp.pji) : (exp.pji, exp.pij)
            let (expDij, expDji) = sameOrientation ? (exp.dij, exp.dji) : (exp.dji, exp.dij)
            let expDelta = sameOrientation ? exp.delta : -exp.delta
            #expect(abs(w.cGD - exp.cGD) < Self.fixtureTolerance, "\(label) \(w.from)-\(w.to) cGD")
            #expect(abs(w.pij - expPij) < Self.fixtureTolerance,
                    "\(label) \(w.from)-\(w.to) pij: \(w.pij) vs \(expPij)")
            #expect(abs(w.pji - expPji) < Self.fixtureTolerance, "\(label) \(w.from)-\(w.to) pji")
            #expect(abs(w.dij - expDij) < Self.fixtureTolerance,
                    "\(label) \(w.from)-\(w.to) dij: \(w.dij) vs \(expDij)")
            #expect(abs(w.dji - expDji) < Self.fixtureTolerance, "\(label) \(w.from)-\(w.to) dji")
            #expect(abs(w.delta - expDelta) < Self.fixtureTolerance, "\(label) \(w.from)-\(w.to) delta")
            // Structural: shares partition the edge weight.
            #expect(abs((w.dij + w.dji) - w.cGD) < 1e-9, "\(label) \(w.from)-\(w.to): dij+dji != cGD")
        }
    }

    // MARK: - asymmetric_popgraph

    func assertAsymmetricPopulationGraphMatches(_ graph: Graph, _ fixture: FAsymPopgraph, label: String) {
        let directed = AsymmetricPopulationGraph(graph: graph)

        #expect(directed.edges.count == fixture.edgeCount, "\(label): directed edge count")

        var expected: [String: Double] = [:]
        for e in fixture.edges { expected["\(e.from)\u{1}\(e.to)"] = e.weight ?? 0 }

        let names = Dictionary(uniqueKeysWithValues: directed.nodes.map { ($0.id, $0.name) })
        var actualSum = 0.0
        for edge in directed.edges {
            guard let from = names[edge.fromNode], let to = names[edge.toNode] else {
                Issue.record("\(label): edge with unknown endpoint"); continue
            }
            actualSum += edge.weight
            guard let expWeight = expected["\(from)\u{1}\(to)"] else {
                Issue.record("\(label): unexpected directed edge \(from)->\(to)"); continue
            }
            #expect(abs(edge.weight - expWeight) < Self.fixtureTolerance,
                    "\(label) \(from)->\(to): \(edge.weight) vs \(expWeight)")
        }
        #expect(abs(actualSum - fixture.weightSum) < 1e-8,
                "\(label): total weight \(actualSum) vs \(fixture.weightSum)")
    }
}
