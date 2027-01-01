//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeoTIFFImportTests+Fixtures.swift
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

extension GeoTIFFImportTests {

    struct GeoTIFFFixtureFile: Decodable {
        let cases: [GeoTIFFFixture]
    }

    struct GeoTIFFFixture: Decodable {
        let id: String
        let file: String
        let expected: ExpectedRaster
        let crop: CropBox?
        let cropped: ExpectedRaster?
        let points: [SampledPoint]?
    }

    struct CellCenter: Decodable {
        let row: Int
        let col: Int
        let longitude: Double
        let latitude: Double
    }

    struct SampledPoint: Decodable {
        let population: String
        let longitude: Double
        let latitude: Double
        let value: Double?
    }

    struct CropBox: Decodable {
        let west: Double
        let east: Double
        let south: Double
        let north: Double
    }

    struct ExpectedRaster: Decodable {
        let rows: Int
        let cols: Int
        let west: Double
        let east: Double
        let south: Double
        let north: Double
        let epsg: Int?
        let proj: String?
        let centers: [CellCenter]?
        let missing: Int
        let sum: Double
        let sumOfSquares: Double
        let values: [Double?]?
    }

    static let fixtureDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("Fixtures")

    func loadFixtures() throws -> [String: GeoTIFFFixture] {
        let url = Self.fixtureDirectory.appendingPathComponent("geotiff_fixtures.json")
        let file = try JSONDecoder().decode(GeoTIFFFixtureFile.self, from: Data(contentsOf: url))
        return Dictionary(uniqueKeysWithValues: file.cases.map { ($0.id, $0) })
    }

    func expectMatches(_ raster: Raster, _ expected: ExpectedRaster) {
        #expect(raster.rows == expected.rows)
        #expect(raster.cols == expected.cols)
        #expect(abs(raster.extent.west - expected.west) < 1e-9 * max(abs(expected.west), 1))
        #expect(abs(raster.extent.east - expected.east) < 1e-9 * max(abs(expected.east), 1))
        #expect(abs(raster.extent.south - expected.south) < 1e-9 * max(abs(expected.south), 1))
        #expect(abs(raster.extent.north - expected.north) < 1e-9 * max(abs(expected.north), 1))
        #expect(raster.epsg == expected.epsg)
        if let proj = expected.proj {
            // PROJ's own definition of the file's system, read by our parser, is the projection we imported.
            #expect(CoordinateReferenceSystem(definition: proj)?.projection == raster.crs.projection)
        }
        for center in expected.centers ?? [] {
            let actual = raster.cellCenter(row: center.row, col: center.col)
            #expect(abs(actual.longitude - center.longitude) < 1e-9)
            #expect(abs(actual.latitude - center.latitude) < 1e-9)
        }
        #expect(raster.missingCount == expected.missing)
        let present = raster.values.filter { !$0.isNaN }.map(Double.init)
        let sum = present.reduce(0, +)
        let sumOfSquares = present.reduce(0) { $0 + $1 * $1 }
        #expect(abs(sum - expected.sum) <= 1e-6 * max(abs(expected.sum), 1))
        #expect(abs(sumOfSquares - expected.sumOfSquares) <= 1e-6 * max(abs(expected.sumOfSquares), 1))
        guard let values = expected.values else { return }
        #expect(values.count == raster.values.count)
        var mismatches = 0
        for (actual, wanted) in zip(raster.values, values) {
            if let wanted {
                if Float(wanted) != actual { mismatches += 1 }
            } else if !actual.isNaN {
                mismatches += 1
            }
        }
        #expect(mismatches == 0)
    }
}
