//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DownstreamPopgraphTests.swift
//  GraphTests
//
//  Validates the downstream population-graph operations ported from gstudio
//  1.14 (the "mimic swift package" release) for numerical identity against
//  real R output:
//
//    - GraphAsymmetries          <- graph_asymmetries()
//    - AsymmetricWeights         <- asymmetric_weights()
//    - AsymmetricPopulationGraph <- asymmetric_popgraph()
//    - CongruenceTopology        <- congruence_topology()
//    - TestCongruence            <- test_congruence()   (== R's cor.test)
//    - Graph.subtractingEdges    <- `-.popgraph`
//
//  Fixtures/downstream_{real,small}.json were produced by
//  Fixtures/generate_downstream_fixtures.R (needs gstudio >= 1.14) running those
//  R functions on:
//    - the arapat / cornus population graphs, rebuilt edge-for-edge from the
//      existing popgraph_<name>_fixture.json so the input graph is identical to
//      what the Swift side constructs; and
//    - the small hand-built graphs from gstudio's own test files.
//
//  Created by Rodney Dyer on 2026.09.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
import Foundation
@testable import Graph

struct DownstreamPopgraphTests {

    @Test(arguments: ["arapat", "cornus"])
    func graphAsymmetriesMatchRealR(_ name: String) throws {
        let dataset = try #require(loadReal()[name])
        let graph = buildGraph(nodeNames: dataset.nodes, edges: dataset.edges)
        try assertGraphAsymmetriesMatch(graph, dataset.graphAsymmetries, label: name)
    }

    @Test func graphAsymmetriesMatchSmallHandGraphs() throws {
        let small = try loadSmall()
        try assertGraphAsymmetriesMatch(buildGraph(nodeNames: small.triangle.nodes, edges: small.triangle.edges),
                                        small.triangle.graphAsymmetries, label: "triangle")
        try assertGraphAsymmetriesMatch(buildGraph(nodeNames: small.quad.nodes, edges: small.quad.edges),
                                        small.quad.graphAsymmetries, label: "quad")
    }

    /// gstudio 1.15: `scale = Inf` is the flat kernel (every weight `1/kᵢ`), and
    /// `gamma` is an alias for `scale`.
    @Test func graphAsymmetriesFlatKernelAndGammaMatchR() throws {
        let small = try loadSmall()
        let triangle = buildGraph(nodeNames: small.triangle.nodes, edges: small.triangle.edges)
        try assertGraphAsymmetriesMatch(triangle, small.triangle.graphAsymmetriesFlat,
                                        scale: .infinity, label: "triangle flat")
        try assertGraphAsymmetriesMatch(triangle, small.triangle.graphAsymmetriesGamma,
                                        scale: 0.5, label: "triangle gamma 0.5")
    }

    /// gstudio 1.15: isolated nodes no longer abort `graph_asymmetries()`; their
    /// bandwidth is NA and they contribute no edges.
    @Test func graphAsymmetriesAllowsIsolatedNodes() throws {
        let small = try loadSmall()
        let graph = buildGraph(nodeNames: small.isolated.nodes, edges: small.isolated.edges)
        try assertGraphAsymmetriesMatch(graph, small.isolated.graphAsymmetries, label: "isolated")
        let weights = try #require(small.isolated.asymmetricWeights)
        assertAsymmetricWeightsMatch(graph, weights, label: "isolated")
    }

    /// gstudio 1.15: when the plain Gaussian kernel underflows (tiny bandwidth), it
    /// falls back to log-sum-exp instead of returning NaN.
    @Test func graphAsymmetriesUnderflowFallbackMatchesR() throws {
        let small = try loadSmall()
        let graph = buildGraph(nodeNames: small.underflow.nodes, edges: small.underflow.edges)
        let bandwidth = try #require(small.underflow.bandwidth)
        try assertGraphAsymmetriesMatch(graph, small.underflow.graphAsymmetries,
                                        bandwidth: .fixed(bandwidth), label: "underflow")
    }

    @Test func graphAsymmetriesRejectsInvalidBandwidth() throws {
        let small = try loadSmall()
        let graph = buildGraph(nodeNames: small.triangle.nodes, edges: small.triangle.edges)
        #expect(GraphAsymmetries(graph: graph, scale: 0) == nil)
        #expect(GraphAsymmetries(graph: graph, scale: -1) == nil)
        #expect(GraphAsymmetries(graph: graph, bandwidth: .fixed(0)) == nil)
        #expect(GraphAsymmetries(graph: graph, bandwidth: .perNode(["A": 1, "B": 2])) == nil) // missing C
    }

    @Test func graphAsymmetriesScaleAndFixedBandwidth() throws {
        let small = try loadSmall()
        let graph = buildGraph(nodeNames: small.triangle.nodes, edges: small.triangle.edges)

        let base = try #require(GraphAsymmetries(graph: graph))
        let scaled = try #require(GraphAsymmetries(graph: graph, scale: 2))
        for (name, b) in base.bandwidth {
            #expect(abs((scaled.bandwidth[name] ?? 0) - 2 * b) < 1e-12)
        }

        let fixed = try #require(GraphAsymmetries(graph: graph, bandwidth: .fixed(2)))
        #expect(fixed.bandwidth.values.allSatisfy { abs($0 - 2) < 1e-12 })
    }

    @Test(arguments: ["arapat", "cornus"])
    func asymmetricWeightsMatchRealR(_ name: String) throws {
        let dataset = try #require(loadReal()[name])
        let graph = buildGraph(nodeNames: dataset.nodes, edges: dataset.edges)
        assertAsymmetricWeightsMatch(graph, dataset.asymmetricWeights, label: name)
    }

    @Test func asymmetricWeightsMatchSmallHandGraph() throws {
        let small = try loadSmall()
        let quadWeights = try #require(small.quad.asymmetricWeights)
        assertAsymmetricWeightsMatch(buildGraph(nodeNames: small.quad.nodes, edges: small.quad.edges),
                                     quadWeights, label: "quad")
    }

    /// gstudio 1.15: a hub with more near-equal neighbour distances than
    /// `perplexity` used to drive sigma to underflow (`0/0`); the data-driven
    /// bracket, perplexity cap and stabilised kernel keep it finite.
    @Test func asymmetricWeightsNearEqualHubMatchesR() throws {
        let small = try loadSmall()
        let weights = try #require(small.hub.asymmetricWeights)
        let graph = buildGraph(nodeNames: small.hub.nodes, edges: small.hub.edges)
        assertAsymmetricWeightsMatch(graph, weights, label: "hub")
        #expect(AsymmetricWeights(graph: graph).allSatisfy { $0.pij.isFinite && $0.pji.isFinite })
    }

    @Test(arguments: ["arapat", "cornus"])
    func asymmetricPopulationGraphMatchesRealR(_ name: String) throws {
        let dataset = try #require(loadReal()[name])
        let graph = buildGraph(nodeNames: dataset.nodes, edges: dataset.edges)
        assertAsymmetricPopulationGraphMatches(graph, dataset.asymmetricPopgraph, label: name)
    }

    @Test func asymmetricPopulationGraphPreservesTotalDistance() throws {
        let small = try loadSmall()
        let fixture = try #require(small.quad.asymmetricPopgraph)
        let graph = buildGraph(nodeNames: small.quad.nodes, edges: small.quad.edges)
        let directed = AsymmetricPopulationGraph(graph: graph)

        #expect(directed.edges.count == 2 * graph.edges.count)
        let undirectedTotal = graph.edges.reduce(0) { $0 + $1.weight }
        let directedTotal = directed.edges.reduce(0) { $0 + $1.weight }
        #expect(abs(directedTotal - undirectedTotal) < 1e-9)
        #expect(abs(directedTotal - fixture.weightSum) < 1e-9)
        #expect(directed.edges.allSatisfy { $0.weight > 0 })
    }

    // MARK: - congruence_topology

    @Test func congruenceTopologyMatchesR() throws {
        let c = try loadSmall().congruence
        let g1 = buildGraph(nodeNames: c.graph1Nodes, edges: c.graph1Edges)
        let g2 = buildGraph(nodeNames: c.graph2Nodes, edges: c.graph2Edges)

        let cong = CongruenceTopology(g1, g2)
        #expect(cong.nodes.count == c.topologyNodeCount)
        #expect(cong.nodes.map { $0.name } == c.topologyNodes)
        #expect(cong.edges.count == c.topologyEdgeCount)

        let names = Dictionary(uniqueKeysWithValues: cong.nodes.map { ($0.id, $0.name) })
        let actual = Set(cong.edges.map { key(names[$0.fromNode]!, names[$0.toNode]!) })
        let expected = Set(c.topologyEdges.map { key($0.from, $0.to) })
        #expect(actual == expected)
    }

    // MARK: - test_congruence

    @Test func congruenceMatchesRCorTest() throws {
        let c = try loadSmall().congruence
        let g1 = buildGraph(nodeNames: c.graph1Nodes, edges: c.graph1Edges)
        let g2 = buildGraph(nodeNames: c.graph2Nodes, edges: c.graph2Edges)

        let result = try #require(TestCongruence(g1, g2))
        #expect(result.df == c.testCongruence.df)
        #expect(abs(result.correlation - c.testCongruence.estimate) < 1e-9,
                "r: \(result.correlation) vs \(c.testCongruence.estimate)")
        #expect(abs(result.statistic - c.testCongruence.statistic) < 1e-9,
                "t: \(result.statistic) vs \(c.testCongruence.statistic)")
        #expect(abs(result.pValue - c.testCongruence.pValue) < 1e-7,
                "p: \(result.pValue) vs \(c.testCongruence.pValue)")
    }

    @Test func congruenceNilWhenNoSharedNodes() {
        let g1 = buildGraph(nodeNames: ["A", "B", "C"],
                            edges: [FEdge(from: "A", to: "B", weight: 1), FEdge(from: "B", to: "C", weight: 1)])
        let g2 = buildGraph(nodeNames: ["X", "Y", "Z"],
                            edges: [FEdge(from: "X", to: "Y", weight: 1), FEdge(from: "Y", to: "Z", weight: 1)])
        #expect(TestCongruence(g1, g2) == nil)
    }

    // MARK: - graph subtraction (`-.popgraph`)

    @Test func graphSubtractionMatchesR() throws {
        let ops = try loadSmall().opsMinus
        let e1 = buildGraph(nodeNames: ops.e1Nodes, edges: ops.e1Edges)
        let e2 = buildGraph(nodeNames: ops.e2Nodes, edges: ops.e2Edges)

        let e3 = try #require(e1.subtractingEdges(in: e2))
        #expect(e3.nodes.count == ops.resultNodeCount)
        #expect(e3.edges.count == ops.resultEdgeCount)

        let names = Dictionary(uniqueKeysWithValues: e3.nodes.map { ($0.id, $0.name) })
        let actual = Set(e3.edges.map { key(names[$0.fromNode]!, names[$0.toNode]!) })
        let expected = Set(ops.resultEdges.map { key($0.from, $0.to) })
        #expect(actual == expected)
    }

    @Test func graphSubtractionRejectsMismatchedNodeSets() {
        let a = buildGraph(nodeNames: ["A", "B", "C"], edges: [FEdge(from: "A", to: "B", weight: 1)])
        let b = buildGraph(nodeNames: ["A", "B"], edges: [FEdge(from: "A", to: "B", weight: 1)])
        #expect(a.subtractingEdges(in: b) == nil)      // b is missing C
        #expect(b.subtractingEdges(in: a) != nil)      // a covers b's node set
    }
}
