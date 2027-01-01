//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticGravityTests+Fixtures.swift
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

extension GeneticGravityTests {

    static let fixtureTolerance = 1e-10

    /// A gamma written by R as a number, or as the string "Inf".
    struct FGamma: Decodable {
        let value: Double
        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let number = try? container.decode(Double.self) {
                value = number
            } else {
                let text = try container.decode(String.self)
                guard text == "Inf" else {
                    throw DecodingError.dataCorruptedError(in: container, debugDescription: "gamma \(text)")
                }
                value = .infinity
            }
        }
    }

    struct FEdge: Decodable { let from: String; let to: String; let weight: Double }

    struct FGravityEdge: Decodable {
        let from: String; let to: String; let weight: Double
        let wFrom: Double; let wTo: Double; let Delta: Double; let Delta0: Double
    }

    struct FScoreRow: Decodable {
        let Stratum: String; let S: Double; let gravity: Double; let balance: Double
        let degree: Int; let component: Int; let S0: Double?; let n: Double?
    }

    struct FDecomposition: Decodable { let sumDelta: Double; let reproduced: Double; let residual: Double }

    struct FScores: Decodable {
        let rows: [FScoreRow]
        let degreeShare: Double?; let corSS0: Double?; let corSDegree: Double?; let gradientShare: Double?
        let dbarDecomposition: FDecomposition?
    }

    struct FGammaCase: Decodable {
        let gamma: FGamma
        let W: [[Double?]]
        let edges: [FGravityEdge]
        let scores: FScores
        let dcgd: [[Double?]]?
    }

    struct FCase: Decodable {
        let nodes: [String]
        let edges: [FEdge]
        let x: [String: Double]?
        let cases: [FGammaCase]
    }

    func loadFixtures() throws -> [String: FCase] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/gravity_fixtures.json")
        return try JSONDecoder.fixtures.decode([String: FCase].self, from: Data(contentsOf: url))
    }

    func buildGraph(_ fixture: FCase) -> Graph {
        let nodes = fixture.nodes.map { Node(name: $0, size: 1.0) }
        let byName = Dictionary(uniqueKeysWithValues: nodes.map { ($0.name, $0) })
        let edges = fixture.edges.map { Edge(fromNode: byName[$0.from]!, toNode: byName[$0.to]!, weight: $0.weight) }
        return Graph(nodes: nodes, edges: edges)
    }

    /// `nil` in a fixture is R's NA / Inf: matches any non-finite value.
    func matches(_ actual: Double, _ expected: Double?, tolerance: Double = Self.fixtureTolerance) -> Bool {
        guard let expected else { return !actual.isFinite }
        return abs(actual - expected) < tolerance
    }

    static let caseNames = ["chain", "chain_x", "tree", "disjoint", "gravity"]

    /// The fixture with every edge weight multiplied by `factor`.
    func FCaseScaled(_ fixture: FCase, by factor: Double) -> FCase {
        FCase(nodes: fixture.nodes,
              edges: fixture.edges.map { FEdge(from: $0.from, to: $0.to, weight: $0.weight * factor) },
              x: fixture.x, cases: [])
    }
}
