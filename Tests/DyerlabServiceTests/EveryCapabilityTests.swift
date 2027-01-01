//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EveryCapabilityTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen
import Testing
@testable import DyerlabService

/// Runs every capability the catalog has, so that none can be added without working.
struct EveryCapabilityTests {

    /// The options each capability needs beyond its defaults, and fewer permutations.
    static let options: [String: [String: JSONValue]] = [
        "allele_frequencies": ["loci": .array([.string("LTRS")])],
        "genetic_structure": ["permutations": .integer(19)],
        "genetic_isolation": ["permutations": .integer(19)],
        "genetic_distance": ["measure": .string("nei")],
        "rarefaction": ["draws": .integer(19)],
        "admixture": ["clusters": .integer(2), "starts": .integer(1)],
        "edge_support": ["bootstraps": .integer(5)],
        "filter_populations": ["action": .string("keep"), "quantity": .string("latitude"),
                               "comparison": .string("greater_than"), "value": .number(27)],
        "select_populations": ["action": .string("remove"), "populations": .array([.string("32")])],
        "select_groups": ["action": .string("keep"), "grouping": .string("Cluster"),
                          "groups": .array([.string("SON-B")])],
        "select_loci": ["action": .string("remove"), "loci": .array([.string("LTRS")])],
        "filter_loci": ["action": .string("keep"), "quantity": .string("MAF"), "comparison": .string("greater_than"),
                        "value": .number(0.4)],
        "outlier_loci": ["simulations": .integer(10_000)],
        "shortest_path": ["from": .string("BaC"), "to": .string("SenBas")],
        "isolation_by_graph_distance": ["permutations": .integer(19)],
        "source_sink_gradient": ["axis": .string("latitude"), "permutations": .integer(19)],
        "graph_congruence": ["other": .string("other")],
        "correlation": ["columns": .array([.string("x"), .string("y")])],
        "linear_regression": ["response": .string("y"), "predictors": .array([.string("x")])],
        "row_distances": ["columns": .array([.string("x"), .string("y")])],
        "mantel_test": ["predictor": .string("distances b"), "permutations": .integer(19)],
        "plot_columns": ["form": .string("scatter"), "y": .string("y"), "x": .string("x")],
    ]

    /// Thirty loci with two alleles, which the beetles' microsatellites don't have.
    private static var snps: ImportedDataset {
        var rng = SplitMix64(seed: 6)
        let people = (0..<60).map { Individual(name: "i\($0)") }
        let columns = (0..<30).map { _ -> BiallelicColumn in
            let shares = (0..<4).map { _ in Double.random(in: 0.25...0.75, using: &rng) }
            return BiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), codes: people.indices.map { person in
                let p = shares[person / 15]
                return 1 + (0..<2).reduce(UInt8(0)) { sum, _ in
                    sum + (Double.random(in: 0..<1, using: &rng) < p ? 1 : 0)
                }
            })
        }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: people, loci: (0..<30).map { Locus(name: "S\($0)") }, columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: people.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\($0 / 15)")])
            }))
    }

    static func service() async throws -> AnalysisService {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        _ = try await service.open(example: .lopho)
        await service.add(snps, name: "snps")
        let lopho = try await service.dataset("lopho").content as! GraphSnapshot
        await service.add(GraphSnapshot(nodes: lopho.nodes, edges: Array(lopho.edges.dropFirst(5))), name: "other")
        let x = (0..<12).map(Double.init), y = x.map { 2 * $0 + sin($0 * 3) }
        let table = try #require(TableDataset([
            FigureColumn(name: "x", values: .numbers(x)), FigureColumn(name: "y", values: .numbers(y)),
            FigureColumn(name: "group", values: .text(x.map { $0 < 6 ? "a" : "b" })),
        ]))
        await service.add(table, name: "table")
        for name in ["distances a", "distances b"] {
            let matrix = Matrix(12, 12, 0.0)
            let values = name.hasSuffix("a") ? x : y
            for i in 0..<12 { for j in 0..<12 { matrix[i, j] = abs(values[i] - values[j]) } }
            matrix.rowNames = x.map { "u\(Int($0))" }
            matrix.colNames = matrix.rowNames
            await service.add(try #require(TableDataset(matrix)), name: name)
        }
        return service
    }

    static func dataset(for description: CapabilityDescription) -> String {
        switch description.accepts {
        case .genotypes: description.id == "outlier_loci" ? "snps" : "arapat"
        case .graph: "lopho"
        default: ["mantel_test", "eigendecomposition"].contains(description.id) ? "distances a" : "table"
        }
    }

    @Test(arguments: CapabilityCatalog.standard.capabilities.map(\.description.id))
    func runs(id: String) async throws {
        let service = try await Self.service()
        let description = try #require(service.catalog[id: id]?.description)
        let name = Self.dataset(for: description)
        let reply = try await service.run(id, on: name, options: Self.options[id] ?? [:])
        let markdown = reply.result.markdown()
        if let folder = ProcessInfo.processInfo.environment["CAPABILITY_OUTPUT"] {
            try markdown.write(toFile: "\(folder)/\(id).md", atomically: true, encoding: .utf8)
        }
        #expect(!reply.result.blocks.isEmpty && reply.result.request.hasPrefix(description.title))
        // A {key} left in a report means a value was missing.
        #expect(markdown.firstMatch(of: /\{[A-Za-z0-9]+\}/) == nil, "\(markdown)")
        #expect(reply.dataset?.profile.kind == description.makes)
        // The same request gives the same result, and the result can be sent as JSON.
        let again = try await service.run(id, on: name, options: Self.options[id] ?? [:])
        #expect(again.result.markdown() == markdown)
        _ = try JSONEncoder().encode(reply.result.json())
    }

    @Test func plotsDraw() async throws {
        let service = try await Self.service()
        for (id, name, options) in [
            ("genetic_diversity", "arapat", ["output": JSONValue.string("plot"), "by": .string("latitude")]),
            ("outlier_loci", "snps", ["simulations": .integer(10_000)]),
            ("population_map", "arapat", ["size": .string("He")]), ("graph_map", "lopho", [:]),
            ("graph_plot", "lopho", [:]),
            ("plot_columns", "table", ["form": .string("scatter"), "y": .string("y"), "x": .string("x")]),
        ] {
            let result = try await service.run(id, on: name, options: options).result
            let images = await result.images()
            #expect(!images.isEmpty && images.allSatisfy { $0.starts(with: [0x89, 0x50, 0x4E, 0x47]) }, "\(id)")
        }
    }
}
