//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PermutePopgraphTests.swift
//  PopulationGeneticsTests
//
//  PermutePopgraph against gstudio's permute_popgraph() (1.17), draw for draw,
//  on real genotypes, and PopulationGraph's handling of a variable that is
//  constant within every stratum
//  (Fixtures/generate_permute_popgraph_fixtures.R).
//
//  Created by Rodney Dyer on 2026.09.11.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
import Foundation
import Matrix
import Graph
@testable import PopulationGenetics

struct PermutePopgraphTests {

    struct Row: Decodable { let from: String; let to: String; let weight: Double; let probability: Double? }
    struct Bootstrap: Decodable { let nboot: Int; let seed: Int; let dropped: [String]; let rows: [Row] }
    struct Constant: Decodable { let groups: [String]; let x: [[Double]]; let edges: [Row]; let sizes: [Double] }
    struct Fixtures: Decodable { let cornus: Bootstrap; let arapat: Bootstrap; let constant: Constant }

    private func fixtureURL(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
    }

    private func fixtures() throws -> Fixtures {
        try JSONDecoder().decode(Fixtures.self, from: Data(contentsOf: fixtureURL("permute_popgraph_fixtures.json")))
    }

    /// Every individual's genotypes as a multivariate matrix, with their populations.
    private func genotypes(_ name: String) throws -> (data: Matrix, groups: [String]) {
        let csv = try String(contentsOf: fixtureURL("\(name)_genotypes.csv"), encoding: .utf8)
        let imported = try importPopulationTable(csv: csv, layout: PopulationImportLayout(
            strataColumns: ["Population"], nameColumn: "ID"))
        let groups = imported.matrix.individuals.map { individual in
            imported.strata[individual.id]?.first(where: { $0.level == "Population" })?.name ?? ""
        }
        return (imported.matrix.multivariateMatrix(), groups)
    }

    private func key(_ a: String, _ b: String) -> Set<String> { [a, b] }

    @Test(arguments: ["cornus", "arapat"])
    func bootstrapSupportMatchesGstudio(_ name: String) throws {
        let all = try fixtures()
        let fixture = name == "cornus" ? all.cornus : all.arapat
        let (data, groups) = try genotypes(name)
        #expect(strataTooSmallToBootstrap(groups).map(\.name) == fixture.dropped.sorted())
        if !fixture.dropped.isEmpty {
            #expect(PermutePopgraph(data: data, groups: groups, bootstraps: 1, seed: 1) == nil)
        }

        let kept = groups.indices.filter { !fixture.dropped.contains(groups[$0]) }
        let result = try #require(PermutePopgraph(data: data.submatrix(kept, Array(0..<data.cols)),
                                                  groups: kept.map { groups[$0] },
                                                  bootstraps: fixture.nboot, seed: fixture.seed))
        #expect(result.count == fixture.rows.count)
        let expected = Dictionary(uniqueKeysWithValues: fixture.rows.map { (key($0.from, $0.to), $0) })
        for row in result {
            let r = try #require(expected[key(row.from, row.to)], "\(name): \(row.from)-\(row.to) isn't in R's graph")
            #expect(abs(row.weight - r.weight) < 1e-9, "\(name) \(row.from)-\(row.to)")
            // Support is k/B, so it matches exactly when every draw does.
            #expect(abs(row.probability - (r.probability ?? .nan)) < 1e-12, "\(name) \(row.from)-\(row.to)")
        }
    }

    @Test func aVariableConstantWithinStrataIsDropped() throws {
        let fixture = try fixtures().constant
        let x = Matrix(fixture.x.count, fixture.x[0].count, 0.0)
        for (i, row) in fixture.x.enumerated() { for (j, value) in row.enumerated() { x[i, j] = value } }
        let graph = try #require(PopulationGraph(x: x, groups: fixture.groups))
        let edges = graph.undirectedEdgeList()
        #expect(edges.count == fixture.edges.count)
        let expected = Dictionary(uniqueKeysWithValues: fixture.edges.map { (key($0.from, $0.to), $0.weight) })
        for edge in edges {
            #expect(abs(edge.weight - (expected[key(edge.from, edge.to)] ?? .nan)) < 1e-8, "\(edge.from)-\(edge.to)")
        }
        for (node, size) in zip(graph.nodes, fixture.sizes) { #expect(abs(node.size - size) < 1e-8, "\(node.name)") }
    }

    @Test func aGraphNeedsVariationWithinStrata() {
        let x = Matrix(6, 1, 0.0)
        for i in 0..<6 { x[i, 0] = Double(i / 2) }
        #expect(PopulationGraph(x: x, groups: ["A", "A", "B", "B", "C", "C"]) == nil)
    }
}
