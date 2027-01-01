//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RandomizedShortestPathsTests+Fixtures.swift
//  MatrixTests
//
//  What the tests read from R’s fixtures, and the helpers that compare with it.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix

extension RandomizedShortestPathsTests {

    struct RSPFixtureFile: Decodable {
        let cases: [RSPFixture]
    }

    struct RSPFixture: Decodable {
        struct Extent: Decodable { let west, east, south, north: Double }
        struct Site: Decodable { let longitude, latitude: Double }
        struct Distances: Decodable { let total, net: [[Double]]; let free: [[Double?]] }
        struct ThetaCase: Decodable { let theta: Double; let conductance, areaCorrected: Distances }

        let id: String
        let crs: String
        let rows: Int
        let cols: Int
        let extent: Extent
        let directions: Int
        let values: [Double?]
        let sites: [Site]
        let steps: [[Double]]
        let leastCost: [[Double]]
        let thetas: [ThetaCase]

        func raster() throws -> Raster {
            let extent = try #require(RasterExtent(west: extent.west, east: extent.east, south: extent.south,
                                                   north: extent.north))
            let crs = try #require(CoordinateReferenceSystem(definition: crs))
            return try #require(Raster(name: id, rows: rows, cols: cols, extent: extent, crs: crs,
                                       values: values.map { $0.map(Float.init) ?? .nan }))
        }

        func graph(_ walk: CellGraph.ReferenceWalk = .conductance) throws -> CellGraph {
            try #require(CellGraph(resistance: try raster(), neighbours: directions == 8 ? .eight : .four,
                                   referenceWalk: walk))
        }

        func siteNodes(on graph: CellGraph) throws -> [Int] {
            try sites.map { try #require(graph.node(longitude: $0.longitude, latitude: $0.latitude)) }
        }
    }

    func loadRSPFixtures() throws -> [String: RSPFixture] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/rsp_fixtures.json")
        let file = try JSONDecoder().decode(RSPFixtureFile.self, from: Data(contentsOf: url))
        return Dictionary(uniqueKeysWithValues: file.cases.map { ($0.id, $0) })
    }

    static let fixtureIDs = ["utm_queen", "utm_rook", "lonlat_30n", "lonlat_60n"]

    /// The largest relative difference between two matrices, treating entries both zero as equal.
    func worstRelativeDifference(_ a: [[Double]], _ b: [[Double?]]) -> Double {
        var worst = 0.0
        for (rowA, rowB) in zip(a, b) {
            for (x, y) in zip(rowA, rowB) {
                guard let y else { continue }
                worst = max(worst, abs(x - y) / max(abs(y), 1e-12))
            }
        }
        return worst
    }

    /// A landscape of uniform resistance with a few bumps, for the limit tests.
    func testSurface(rows: Int = 6, cols: Int = 7, missingColumn: Int? = nil) throws -> Raster {
        var values: [Float] = []
        for row in 0 ..< rows {
            for col in 0 ..< cols {
                values.append(col == missingColumn ? .nan : 1 + Float((row * 7 + col * 3) % 5))
            }
        }
        let extent = try #require(RasterExtent(west: 500_000, east: 500_000 + Double(cols) * 50,
                                               south: 3_300_000, north: 3_300_000 + Double(rows) * 50))
        let crs = try #require(CoordinateReferenceSystem(epsg: 32612))
        return try #require(Raster(name: "test", rows: rows, cols: cols, extent: extent, crs: crs, values: values))
    }

    /// The reference walk's expected cost of reaching `target` from every node, by a dense solve of
    /// (I − P_t) h = (P ∘ C) 1, with the target's row of P zeroed.
    func randomWalkCosts(_ graph: CellGraph, target: Int) -> [Double] {
        let n = graph.nodeCount
        var a = [[Double]](repeating: [Double](repeating: 0, count: n + 1), count: n)
        for k in 0 ..< n {
            a[k][k] = 1
            guard k != target else { continue }
            let steps = graph.steps(from: k)
            let total = steps.reduce(0) { $0 + graph.walkWeights[$1] }
            for step in steps {
                let p = graph.walkWeights[step] / total
                a[k][Int(graph.targets[step])] -= p
                a[k][n] += p * graph.costs[step]
            }
        }
        // Gaussian elimination with partial pivoting.
        for column in 0 ..< n {
            let pivot = (column ..< n).max { abs(a[$0][column]) < abs(a[$1][column]) }!
            a.swapAt(column, pivot)
            for row in 0 ..< n where row != column && a[row][column] != 0 {
                let factor = a[row][column] / a[column][column]
                for k in column ... n { a[row][k] -= factor * a[column][k] }
            }
        }
        return (0 ..< n).map { a[$0][n] / a[$0][$0] }
    }
}
