//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GravitySurfaceTests.swift
//  GraphTests
//
//  The source-sink surface against gstudio's gravity_surface(), cell by cell
//  (Fixtures/generate_gravity_surface_fixtures.R).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation
import Testing
import Matrix
@testable import Graph

struct GravitySurfaceTests {

    struct Grid: Decodable { let x: [Double], y: [Double], component: [Int?], S: [Double?] }
    struct Fixtures: Decodable {
        let from: [String], to: [String], weight: [Double], nodes: [String], longitude: [Double], latitude: [Double]
        let clip: [[[[Double]]]], hull: Grid, nodesMask: Grid, voronoi: Grid, clipped: Grid
    }

    private func load() throws -> (fixtures: Fixtures, graph: Graph) {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/gravity_surface_fixtures.json")
        let fixtures = try JSONDecoder().decode(Fixtures.self, from: Data(contentsOf: url))
        let n = fixtures.nodes.count
        let adjacency = Matrix(n, n, 0.0)
        adjacency.rowNames = fixtures.nodes
        adjacency.colNames = fixtures.nodes
        for (e, weight) in fixtures.weight.enumerated() {
            let i = try #require(fixtures.nodes.firstIndex(of: fixtures.from[e]))
            let j = try #require(fixtures.nodes.firstIndex(of: fixtures.to[e]))
            adjacency[i, j] = weight
            adjacency[j, i] = weight
        }
        let graph = Graph(adjacency: adjacency)
        for (i, name) in fixtures.nodes.enumerated() {
            graph.node(name: name)?.coordinate = CLLocationCoordinate2D(latitude: fixtures.latitude[i],
                                                                        longitude: fixtures.longitude[i])
        }
        return (fixtures, graph)
    }

    private func check(_ surface: GravitySurface?, _ expected: Grid) throws {
        let surface = try #require(surface)
        let n = expected.x.count, raster = surface.raster
        #expect(raster.rows == n && raster.cols == n)
        let half = (expected.x[1] - expected.x[0]) / 2
        #expect(abs(raster.extent.west - (expected.x[0] - half)) < 1e-9)
        #expect(abs(raster.extent.north - (expected.y[n - 1] + (expected.y[1] - expected.y[0]) / 2)) < 1e-9)
        var differing = 0
        for row in 0..<n {
            for column in 0..<n {
                let mine = row * n + column, theirs = (n - 1 - row) * n + column       // R runs south to north
                let value = Double(raster.values[mine])
                let matches = expected.S[theirs].map { abs(value - $0) < 1e-5 * max(1, abs($0)) } ?? value.isNaN
                if !matches || surface.components[mine] != expected.component[theirs] { differing += 1 }
            }
        }
        #expect(differing == 0)
    }

    @Test func surfacesMatchGstudio() throws {
        let (fixtures, graph) = try load()
        try check(GravitySurface(graph: graph, gridSize: 24), fixtures.hull)
        try check(GravitySurface(graph: graph, mask: .nodes, maskDistance: 0.5, gridSize: 24), fixtures.nodesMask)
        try check(GravitySurface(graph: graph, interpolation: .voronoi, gridSize: 24), fixtures.voronoi)
    }

    @Test func clippingKeepsHolesOut() throws {
        let (fixtures, graph) = try load()
        let clip = fixtures.clip.map { polygon in
            polygon.map { ring in ring.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) } }
        }
        try check(GravitySurface(graph: graph, clip: clip, gridSize: 24), fixtures.clipped)
    }

    @Test func otherValuesCanBeMapped() throws {
        let (fixtures, graph) = try load()
        let flat = Dictionary(uniqueKeysWithValues: fixtures.nodes.map { ($0, 2.0) })
        let surface = try #require(GravitySurface(graph: graph, values: flat, gridSize: 10))
        #expect(surface.raster.values.allSatisfy { $0.isNaN || abs($0 - 2) < 1e-6 })
        #expect(GravitySurface(graph: graph, values: ["a": 1]) == nil)
        #expect(GravitySurface(graph: graph, gridSize: 1) == nil)
        graph.node(name: "a")?.coordinate = nil
        #expect(GravitySurface(graph: graph) == nil)
    }

    @Test func collinearPointsHaveNoArea() {
        #expect(GravitySurface.hull([.init(0, 0), .init(1, 1), .init(2, 2), .init(1, 1)]).count == 2)
        #expect(GravitySurface.hull([.init(0, 0), .init(1, 0), .init(1, 1), .init(0, 1), .init(0.5, 0.5)]).count == 4)
    }
}
