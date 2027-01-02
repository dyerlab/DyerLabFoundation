//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ConformanceTests+Fixtures.swift
//  DyerlabLanguageTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabLanguage
@testable import DyerlabService
import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen
import Testing

extension ConformanceTests {

    /// 120 loci along a contig, five of them with a rare allele, and all with two alleles, which the beetles'
    /// microsatellites don't have.
    private static var snps: ImportedDataset {
        var rng = SplitMix64(seed: 6)
        let people = (0..<60).map { Individual(name: "i\($0)") }
        let columns = (0..<120).map { locus -> BiallelicColumn in
            let shares = (0..<4).map { _ in Double.random(in: locus < 5 ? 0.01...0.03 : 0.25...0.75, using: &rng) }
            return BiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), codes: people.indices.map { person in
                let p = shares[person / 15]
                return 1 + (0..<2).reduce(UInt8(0)) { sum, _ in
                    sum + (Double.random(in: 0..<1, using: &rng) < p ? 1 : 0)
                }
            })
        }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: people, loci: (0..<120).map {
                Locus(name: "S\($0)", location: UInt($0 + 1) * 1_000, contig: "1")
            }, columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: people.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\($0 / 15)")])
            }))
    }

    /// A service with a dataset of every kind: beetle genotypes, biallelic loci, cactus graphs and tables.
    static func service() async throws -> AnalysisService {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        _ = try await service.open(example: .lopho)
        await service.add(snps, name: "snps")
        let lopho = try await service.dataset("lopho").content as! GraphSnapshot
        await service.add(GraphSnapshot(nodes: lopho.nodes, edges: Array(lopho.edges.dropFirst(5))), name: "other")
        let x = (0..<12).map(Double.init), y = x.map { 2 * $0 + sin($0 * 3) }
        let climate = try #require(TableDataset([
            FigureColumn(name: "latitude", values: .numbers(x)), FigureColumn(name: "He", values: .numbers(y)),
            FigureColumn(name: "longitude", values: .numbers(x.map { cos($0) })),
            FigureColumn(name: "group", values: .text(x.map { $0 < 6 ? "a" : "b" })),
        ]))
        await service.add(climate, name: "climate")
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

    /// The dataset whose names a capability's examples use.
    static func datasetName(for description: CapabilityDescription) -> String {
        switch description.accepts {
        case .genotypes: ["outlier_loci", "filter_loci"].contains(description.id) ? "snps" : "arapat"
        case .graph: "lopho"
        default: ["mantel_test", "eigendecomposition"].contains(description.id) ? "distances a" : "climate"
        }
    }

    /// The other dataset a request can name.
    static func otherName(for description: CapabilityDescription) -> String {
        description.accepts == .graph ? "other" : "distances b"
    }

    /// Smaller counts, for options an example leaves out.
    static let quick: [String: JSONValue] = [
        "permutations": .integer(19), "draws": .integer(19), "starts": .integer(1), "bootstraps": .integer(5),
        "simulations": .integer(10_000), "clusters": .integer(2),
    ]

    /// Whether a result has a P-value, which then needs Results and Methods.
    static func givesP(_ result: ResultDocument) -> Bool {
        if result.blocks.contains(where: { if case .permutations = $0 { true } else { false } }) { return true }
        return result.tables.contains { table in
            table.columns.contains { column in
                column.numbers.contains { $0 != nil } && column.name.split(separator: " ").contains("P")
            } || zip(table.columns.first?.texts ?? [], table.columns.last?.numbers ?? []).contains { name, value in
                name == "P" && value != nil
            }
        }
    }
}
