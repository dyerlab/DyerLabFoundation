//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticGravityInferenceTests+Fixtures.swift
//  GraphTests
//
//  What the tests read from R’s fixtures, and the helpers that compare with it.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
import Foundation
import Matrix
@testable import Graph

extension GeneticGravityInferenceTests {

    struct FEdge: Decodable { let from: String; let to: String; let weight: Double }

    struct FGraph: Decodable { let nodes: [String]; let edges: [FEdge] }

    struct FMSR: Decodable {
        let z: [Double]; let W: [[Double]]; let nrepet: Int; let seed: Int
        let replicates: [[Double]]
    }

    struct FSourceSink: Decodable {
        let graph: String; let x: [String: Double]; let seed: Int; let nperm: Int
        let null: String; let interior: Bool
        let statistic: Double; let pValue: Double; let nodes: Int; let degreeShare: Double
        let rNull: [Double]
        let adjacency: [[Double]]?
    }

    struct FCGD: Decodable {
        let statistic: Double
        let pValue: Double
        let pairs: Int
        let R2: Double
        let slope: Double
    }

    struct FDCGDFit: Decodable {
        let deltaR2: Double; let pairs: Int; let r2Cgd: Double; let adjR2Dcgd: Double
        let forwardSlope: Double; let reverseSlope: Double; let slopeRatio: Double
    }

    struct FIBGD: Decodable {
        let graph: String; let x: [String: Double]; let seed: Int; let nperm: Int
        let distance: [[Double]]; let forward: [[Double]]
        let cgd: FCGD; let dcgd: FDCGDFit; let dcgdDistanceDeltaR2: Double
    }

    struct FTests: Decodable {
        let msr: [String: FMSR]
        let sourceSink: [String: FSourceSink]
        let ibgd: [String: FIBGD]
    }

    func fixtureURL(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/\(name)")
    }

    func loadTests() throws -> FTests {
        try JSONDecoder.fixtures.decode(FTests.self, from: Data(contentsOf: fixtureURL("gravity_tests_fixtures.json")))
    }

    func loadGraph(_ name: String) throws -> Graph {
        let all = try JSONDecoder.fixtures.decode([String: FGraph].self,
                                           from: Data(contentsOf: fixtureURL("gravity_fixtures.json")))
        let fixture = try #require(all[name])
        let nodes = fixture.nodes.map { Node(name: $0, size: 1.0) }
        let byName = Dictionary(uniqueKeysWithValues: nodes.map { ($0.name, $0) })
        let edges = fixture.edges.map { Edge(fromNode: byName[$0.from]!, toNode: byName[$0.to]!, weight: $0.weight) }
        return Graph(nodes: nodes, edges: edges)
    }

    func matrix(_ rows: [[Double]]) -> Matrix {
        Matrix(rows.count, rows.first?.count ?? 0, rows.flatMap { $0 })
    }

    // MARK: - Supplied weights

    struct FWeights: Decodable {
        struct FWEdge: Decodable {
            let from: String
            let to: String
            let wFrom: Double
            let wTo: Double
            let Delta: Double
        }
        enum Value: Decodable {
            case one(Double)
            case perNode([String: Double])
            init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                if let one = try? container.decode(Double.self) { self = .one(one) } else {
                    self = .perNode(try container.decode([String: Double].self))
                }
            }
        }
        let kind: String; let value: Value; let W: [[Double?]]; let edges: [FWEdge]; let S: [Double]
        let seed: Int; let nperm: Int; let statistic: Double; let pValue: Double; let rNull: [Double]
    }

    struct FWeightCases: Decodable { let weights: [FWeights] }
}
