//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FalsePositiveTests.swift
//  DyerlabLanguageTests
//
//  Simulates data in which there is nothing to find, and counts how often each test finds
//  something at 0.05.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabService
import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen
import Testing

/// Measures the false positive rate of every capability that gives a P-value.
struct FalsePositiveTests {

    /// One way of asking for a test.
    struct Case: Sendable, CustomTestStringConvertible {
        /// The capability.
        let id: String
        /// Its options besides the permutations.
        var options: [String: JSONValue] = [:]
        /// The highest rate allowed, for a test known to find too much, which its result must warn of.
        var knownRate: Double?
        /// Its name among the results.
        var testDescription: String {
            let texts = options.values.compactMap { if case .string(let text) = $0 { text } else { nil } }
            return ([id] + texts.sorted()).joined(separator: " ")
        }
    }

    /// Every test, in the forms that are computed differently.
    static let cases = [
        Case(id: "genetic_structure"), Case(id: "genetic_structure", options: ["statistics": .string("theta")]),
        Case(id: "genetic_structure", options: ["statistics": .string("phi_st_gene_copies")]),
        Case(id: "genetic_isolation"), Case(id: "hardy_weinberg", options: ["table": .string("tests")]),
        Case(id: "isolation_by_graph_distance"),
        Case(id: "source_sink_gradient", options: ["axis": .string("latitude")]),
        // Its pairs of nodes aren't independent.
        Case(id: "graph_congruence", options: ["other": .string("other")], knownRate: 0.25),
        Case(id: "correlation", options: ["columns": .list(["a", "b"])]),
        Case(id: "correlation", options: ["columns": .list(["a", "b"]), "method": .string("spearman")]),
        Case(id: "linear_regression", options: ["response": .string("a"), "predictors": .list(["b"])]),
        Case(id: "mantel_test", options: ["predictor": .string("other")]),
    ]

    /// Simulated datasets for each test.
    static let replicates = 400

    @Test(arguments: cases)
    func theRateIsNominal(_ test: Case) async throws {
        let description = try #require(CapabilityCatalog.standard[id: test.id]?.description)
        var options = test.options
        if description.parameters.contains(where: { $0.name == "permutations" }) {
            options["permutations"] = .integer(99)
        }
        let given = options
        let p = try await withThrowingTaskGroup(of: [Double].self) { group in
            for part in 0..<8 {
                group.addTask {
                    var p: [Double] = []
                    for replicate in stride(from: part, to: Self.replicates, by: 8) {
                        var rng = SplitMix64(seed: UInt64(replicate + 1)), options = given
                        if options["permutations"] != nil { options["seed"] = .integer(replicate + 1) }
                        let service = AnalysisService()
                        let data = try Self.nullData(for: description, using: &rng)
                        let id = await service.add(data, name: "data").id
                        if options.values.contains(.string("other")) {
                            await service.add(try Self.nullData(for: description, using: &rng), name: "other")
                        }
                        p += try Self.pValues(in: try await service.run(test.id, on: id, options: options).result)
                    }
                    return p
                }
            }
            return try await group.reduce(into: []) { $0 += $1 }
        }
        let rate = Double(p.count { $0 <= 0.05 }) / Double(p.count)
        #expect(p.count >= Self.replicates / 2)
        // Four standard errors for as many independent datasets.
        let limit = 0.05 + 4 * (0.05 * 0.95 / Double(Self.replicates)).squareRoot()
        #expect(rate < test.knownRate ?? limit, "\(rate)")
    }
}
