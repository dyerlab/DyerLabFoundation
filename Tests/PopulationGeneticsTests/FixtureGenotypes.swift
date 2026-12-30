//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FixtureGenotypes.swift
//  PopulationGeneticsTests
//
//  Reads the genotype tables in Fixtures/ and the JSON written beside them by the R scripts.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
@testable import PopulationGenetics

/// Genotypes and expected values from `Fixtures/`.
enum FixtureGenotypes {

    /// A file in `Fixtures/`.
    static func url(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
    }

    /// Genotypes from `<name>_genotypes.csv`, with each individual's population.
    static func load(_ name: String) throws -> (matrix: GenotypeMatrix, populations: [String]) {
        let imported = try importPopulationTable(
            csv: String(contentsOf: url("\(name)_genotypes.csv"), encoding: .utf8),
            layout: PopulationImportLayout(strataColumns: ["Population"], nameColumn: "ID"))
        return (imported.matrix, imported.matrix.individuals.indices.map { imported.populationName(at: $0) })
    }

    /// Expected values from an R script's JSON, reading `Inf`, `-Inf` and `NaN`.
    static func expected<Value: Decodable>(_ type: Value.Type, from name: String) throws -> Value {
        try DistanceFixtureData.decoder.decode(type, from: Data(contentsOf: url(name)))
    }
}
