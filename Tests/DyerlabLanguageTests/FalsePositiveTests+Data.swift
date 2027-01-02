//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FalsePositiveTests+Data.swift
//  DyerlabLanguageTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
@testable import DyerlabService
import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen
import Testing

extension FalsePositiveTests {

    /// Data of the kind a capability takes, in which nothing is related to anything.
    static func nullData(for description: CapabilityDescription, using rng: inout SplitMix64) throws
        -> any CapabilityDataset {
        switch description.accepts {
        case .genotypes: genotypes(using: &rng)
        case .graph: graph(using: &rng)
        default: description.id == "mantel_test" ? try distances(using: &rng) : try table(using: &rng)
        }
    }

    /// Eight populations that share their allele frequencies and mate at random, at random places.
    private static func genotypes(using rng: inout SplitMix64) -> ImportedDataset {
        let places = (0..<8).map { _ in
            (Double.random(in: 25...35, using: &rng), Double.random(in: -115 ... -105, using: &rng))
        }
        let people = (0..<80).map {
            Individual(name: "i\($0)", latitude: places[$0 / 10].0, longitude: places[$0 / 10].1)
        }
        let columns = (0..<6).map { _ -> BiallelicColumn in
            let q = Double.random(in: 0.3...0.7, using: &rng)
            return BiallelicColumn(codebook: AlleleCodebook(alleles: ["A", "G"]), codes: people.map { _ in
                1 + (0..<2).reduce(UInt8(0)) { sum, _ in sum + (Double.random(in: 0..<1, using: &rng) < q ? 1 : 0) }
            })
        }
        return ImportedDataset(
            matrix: GenotypeMatrix(individuals: people, loci: (0..<6).map { Locus(name: "L\($0)") }, columns: columns),
            parentage: ParentageDesign(families: []),
            strata: Dictionary(uniqueKeysWithValues: people.enumerated().map {
                ($1.id, [StratumReference(level: "Population", name: "p\($0 / 10)")])
            }))
    }

    /// Sixteen nodes at random places, joined at random by edges of random weight.
    private static func graph(using rng: inout SplitMix64) -> GraphSnapshot {
        let nodes = (0..<16).map { _ in UUID() }.enumerated().map { index, id in
            GraphSnapshot.NodeRecord(id: id, name: "n\(index)", size: 1,
                                     latitude: Double.random(in: 25...35, using: &rng),
                                     longitude: Double.random(in: -115 ... -105, using: &rng))
        }
        var edges: [GraphSnapshot.EdgeRecord] = []
        for i in nodes.indices {
            for j in nodes.indices where j > i && Double.random(in: 0..<1, using: &rng) < 0.3 {
                edges.append(GraphSnapshot.EdgeRecord(fromNode: nodes[i].id, toNode: nodes[j].id,
                                                      weight: Double.random(in: 1...10, using: &rng)))
            }
        }
        return GraphSnapshot(nodes: nodes, edges: edges)
    }

    /// Two unrelated columns.
    private static func table(using rng: inout SplitMix64) throws -> TableDataset {
        try #require(TableDataset(["a", "b"].map { name in
            FigureColumn(name: name, values: .numbers((0..<20).map { _ in Double.random(in: 0...1, using: &rng) }))
        }))
    }

    /// Distances among twelve points at random places.
    private static func distances(using rng: inout SplitMix64) throws -> TableDataset {
        let x = (0..<12).map { _ in Double.random(in: 0...1, using: &rng) }, matrix = Matrix(12, 12, 0.0)
        for i in 0..<12 { for j in 0..<12 { matrix[i, j] = abs(x[i] - x[j]) } }
        matrix.rowNames = x.indices.map { "u\($0)" }
        matrix.colNames = matrix.rowNames
        return try #require(TableDataset(matrix))
    }

    /// The P-values in a result's tables: a column of them, or the value beside "P".
    static func pValues(in result: ResultDocument) throws -> [Double] {
        for table in result.tables {
            if let column = table.columns.first(where: { $0.name == "P" }), case .numbers(let values) = column.values {
                // The last row of a regression is its predictor.
                let found = values.compactMap(\.self)
                let isRegression = table.columns.contains { $0.name == "t" }
                if let last = found.last { return isRegression ? [last] : found }
            }
            if case .text(let names)? = table.columns.first?.values, let row = names.firstIndex(of: "P"),
               case .numbers(let values)? = table.columns.last?.values, let p = values[row] { return [p] }
        }
        return []
    }
}
