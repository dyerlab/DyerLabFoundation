//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BetweennessTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Testing
@testable import PresentationZen

struct BetweennessTests {

    /// igraph 2.3.4's `betweenness(g, normalized = TRUE)` on the lopho graph: with its weights, and with every
    /// weight equal, where many paths tie.
    @Test(arguments: [
        ("geojson", ["BaC": 0.1, "Ctv": 0.21052631578947367, "PtP": 0.24736842105263157, "StR": 0.20526315789473684,
                     "PL": 0.47894736842105262, "SenBas": 0.59473684210526312, "Seri": 0]),
        ("pgraph", ["BaC": 0.13834586466165419, "Ctv": 0.07280701754385965, "PtP": 0.04843358395989975,
                    "StR": 0.19522556390977444, "PL": 0.47894736842105262, "SenBas": 0.52869674185463655,
                    "Seri": 0.00175438596491228]),
    ])
    func matchesIgraph(file: String, expected: [String: Double]) throws {
        let url = try GraphExampleData.url("lopho", extension: file)
        let graph = GraphSnapshot(file == "pgraph" ? try Graph.importPGraph(contentsOf: url)
                                  : try Graph.importGeoJSON(contentsOf: url))
        let values = Dictionary(uniqueKeysWithValues: zip(graph.nodes.map(\.name), graph.normalizedBetweenness()))
        for (name, value) in expected { #expect(abs(try #require(values[name]) - value) < 1e-12, "\(name)") }
    }
}
