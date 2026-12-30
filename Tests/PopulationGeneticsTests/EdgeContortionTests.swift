//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionTests.swift
//  PopulationGeneticsTests
//
//  Edge contortion, its bootstrap and shortest paths against gstudio's edge_contortion() and to_sf(what =
//  "paths") (Fixtures/generate_contortion_fixtures.R).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation
import Testing
import Graph
import Matrix
@testable import PopulationGenetics

struct EdgeContortionTests {

    struct Case: Decodable {
        let mode: String, seed: UInt64, nboot: Int, conf: Double
        let from: [String], to: [String], contortion: [Double?], low: [Double?], high: [Double?]
        let stretch: [String?], line: [Double]
    }
    struct Paths: Decodable {
        let from: [String], to: [String], steps: [Int], cGD: [Double], distance: [Double], contortion: [Double?]
        let line: [Double]
    }
    struct Design: Decodable { let dims: Int, constant_within: Int, rank_within: Int, rank_between: Int }
    struct Fixtures: Decodable {
        let cases: [Case], nodes: [String], longitude: [Double], latitude: [Double], paths: Paths, design: Design
    }

    /// The fixture's graph, placed at its populations' centroids, with the genotypes behind it.
    private func load() throws -> (fixtures: Fixtures, graph: Graph, design: PopulationGraphDesign, data: Matrix,
                                   groups: [String]) {
        let fixtures = try FixtureGenotypes.expected(Fixtures.self, from: "contortion_fixtures.json")
        let (matrix, populations) = try FixtureGenotypes.load("arapat")
        let rows = populations.indices.filter { fixtures.nodes.contains(populations[$0]) }
        let all = matrix.multivariateMatrix()
        let data = all.submatrix(rows, Array(0..<all.cols)), groups = rows.map { populations[$0] }
        let (graph, design) = try #require(estimatePopulationGraph(x: data, groups: groups))
        for (i, name) in fixtures.nodes.enumerated() {
            graph.node(name: name)?.coordinate = CLLocationCoordinate2D(latitude: fixtures.latitude[i],
                                                                        longitude: fixtures.longitude[i])
        }
        return (fixtures, graph, design, data, groups)
    }

    private func isClose(_ a: Double?, _ b: Double?, _ tolerance: Double = 1e-7) -> Bool {
        switch (a, b) {
        case (nil, nil): true
        case (let a?, let b?): abs(a - b) < tolerance
        default: false
        }
    }

    @Test func contortionAndIntervalsMatchGstudio() throws {
        let (fixtures, graph, _, data, groups) = try load()
        for expected in fixtures.cases {
            let reference = try #require(ContortionReference(rawValue: expected.mode))
            let analysis = try #require(EdgeContortionAnalysis(graph: graph, data: data, groups: groups,
                                                               reference: reference, confidence: expected.conf))
            let run = try #require(analysis.perform(options: .init(iterations: expected.nboot, seed: expected.seed)))
            let rows = Dictionary(uniqueKeysWithValues: run.outcome.edges.map { (Set($0.id), $0) })
            #expect(rows.count == expected.from.count)
            for i in expected.from.indices {
                let row = try #require(rows[[expected.from[i], expected.to[i]]])
                #expect(isClose(row.edge.contortion, expected.contortion[i]))
                #expect(isClose(row.interval?.lowerBound, expected.low[i]))
                #expect(isClose(row.interval?.upperBound, expected.high[i]))
                #expect(row.stretch?.rawValue == expected.stretch[i])
            }
            #expect(isClose(run.outcome.line?.intercept, expected.line.first))
            #expect(isClose(run.outcome.line?.slope, expected.line.last))
            #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
        }
    }

    @Test func pathsMatchGstudio() throws {
        let (fixtures, graph, _, _, _) = try load()
        let expected = fixtures.paths
        let result = try #require(GraphPaths(graph: graph, distances: graph.greatCircleDistances()))
        #expect(result.paths.count == expected.from.count)
        for (i, path) in result.paths.enumerated() where i < expected.from.count {
            #expect(path.from == expected.from[i] && path.to == expected.to[i] && path.steps == expected.steps[i])
            #expect(isClose(path.geneticDistance, expected.cGD[i]))
            #expect(isClose(path.distance, expected.distance[i]))
            #expect(isClose(path.contortion, expected.contortion[i]))
        }
        #expect(isClose(result.line?.slope, expected.line.last))
        #expect(GraphPaths(graph: graph)?.paths.allSatisfy { $0.distance == nil && $0.contortion == nil } == true)
    }

    @Test func theDesignIsRecorded() throws {
        let (fixtures, _, design, _, groups) = try load()
        #expect(design.variables == fixtures.design.dims && design.constantWithin == fixtures.design.constant_within)
        #expect(design.rankWithin == fixtures.design.rank_within && design.rankBetween == fixtures.design.rank_between)
        #expect(design.individualCount == groups.count)
        #expect(design.degreesOfFreedomWithin == groups.count - fixtures.nodes.count)
    }

    @Test func unusableDistancesAreLeftOut() throws {
        let (_, graph, _, data, groups) = try load()
        let distances = graph.greatCircleDistances()
        let edge = try #require(graph.undirectedEdgeList().first)
        let i = try #require(distances.rowNames.firstIndex(of: edge.from))
        let j = try #require(distances.rowNames.firstIndex(of: edge.to))
        distances[i, j] = 0
        distances[j, i] = 0
        let result = try #require(EdgeContortions(graph: graph, distances: distances))
        #expect(result.edges.first?.contortion == nil && result.edges.first?.distance == nil)
        #expect(abs(result.edges.compactMap(\.contortion).reduce(0, +)) < 1e-9)
        #expect(EdgeContortions(graph: graph, distances: Matrix(2, 2, 1.0)) == nil)
        #expect(EdgeContortionAnalysis(graph: graph, data: data, groups: groups.map { _ in "A" }) == nil)
    }
}
