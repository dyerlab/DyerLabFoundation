//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationSimulationTests.swift
//  PopulationGeneticsTests
//
//  Forward simulation against gstudio's simulate_pop(engine = "matrix"), genotype by genotype
//  (Fixtures/generate_simulation_fixtures.R).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Matrix
@testable import PopulationGenetics

struct PopulationSimulationTests {

    struct Case: Decodable {
        let name: String, seed: Int, start: [String: [String]], startStrata: [String], ngen: Int
        let end: [String: [String]], endStrata: [String], nextDraw: Double, census: [Int], stoppedAt: Int?
    }
    struct Fixtures: Decodable { let strata: [String], M: [[Double]], away: [[Double]], cases: [Case] }

    private static let loci = ["MS1", "MS2", "SNP"]

    private func pool(_ genotypes: [String: [String]], _ strata: [String]) throws -> GenotypePool {
        let columns = Self.loci.map { locus -> any GenotypeColumn in
            let pairs = (genotypes[locus] ?? []).map { $0.split(separator: ":").map(String.init) }
            let codebook = AlleleCodebook(alleles: pairs.flatMap { $0 })
            return MultiallelicColumn(codebook: codebook, left: pairs.map { codebook.index(of: $0[0]) ?? 0 },
                                      right: pairs.map { codebook.index(of: $0[1]) ?? 0 })
        }
        let matrix = GenotypeMatrix(individuals: strata.map { Individual(name: $0) },
                                    loci: Self.loci.map { Locus(name: $0) }, columns: columns)
        return try #require(GenotypePool(matrix: matrix, strata: strata))
    }

    private func genotypes(_ matrix: GenotypeMatrix, _ locus: String) throws -> [String] {
        let column = try #require(matrix.column(named: locus))
        return (0..<matrix.individualCount).map { row in
            guard let pair = column.alleles(at: row) else { return "" }
            return [pair.0, pair.1].map { column.codebook.label(for: $0) }.sorted().joined(separator: ":")
        }
    }

    private func event(_ rates: [[Double]], _ strata: [String], _ span: ClosedRange<Int> = 1...Int.max) throws
        -> MigrationEvent {
        let matrix = Matrix(rates.count, rates.count, rates.flatMap { $0 })
        matrix.rowNames = strata
        matrix.colNames = strata
        return try #require(MigrationEvent(matrix, generations: span))
    }

    private func simulation(_ name: String, _ fixtures: Fixtures) throws -> PopulationSimulation? {
        let steady = try event(fixtures.M, fixtures.strata)
        return switch name {
        case "individual":
            try PopulationSimulation(mating: .wrightFisher, selfingRate: 0.3,
                                     migration: [event(fixtures.M, fixtures.strata, 1...3),
                                                 event(fixtures.away, fixtures.strata, 5...6)],
                                     mutation: MutationModel(rate: 0.03, process: .stepwise))
        case "parental":
            PopulationSimulation(mating: .wrightFisher, migration: [steady], migrationModel: .parental,
                                 mutation: MutationModel(rate: 0.05, process: .finiteAlleles(states: 6)))
        case "equalFamily":
            PopulationSimulation(mating: .equalFamily, selfingRate: 0.1, migration: [steady])
        case "infinite":
            PopulationSimulation(mating: .equalFamily, mutation: MutationModel(rate: 0.1, process: .infiniteAlleles))
        case "extinction":
            try PopulationSimulation(mating: .wrightFisher, migration: [event(fixtures.away, fixtures.strata)])
        case "lastCensus":
            PopulationSimulation(mating: .equalFamily)
        default:
            PopulationSimulation(mating: .wrightFisher)
        }
    }

    @Test func everyGenotypeMatchesGstudio() throws {
        let fixtures = try FixtureGenotypes.expected(Fixtures.self, from: "simulation_fixtures.json")
        for expected in fixtures.cases {
            let simulation = try #require(try simulation(expected.name, fixtures))
            var rng = RMersenneTwister(seed: expected.seed)
            var census: [Int] = []
            let interval = expected.name == "census" ? 3 : expected.name == "lastCensus" ? 2 : nil
            let start = try pool(expected.start, expected.startStrata)
            let run = try #require(simulation.run(start, generations: expected.ngen, censusEvery: interval,
                                                  using: &rng) { _, generation in
                census.append(generation)
                return expected.name != "census" || generation < 6
            })
            let end = try #require(run.pool.genotypeMatrix())
            #expect(end.strata == expected.endStrata, "\(expected.name)")
            for locus in Self.loci {
                let simulated = try genotypes(end.matrix, locus)
                #expect(simulated == expected.end[locus], "\(expected.name) \(locus)")
            }
            #expect(rng.unifRand() == expected.nextDraw, "\(expected.name)")
            if interval != nil { #expect(census == expected.census) }
            #expect(run.generations == expected.stoppedAt ?? expected.ngen)
            let lost = Set(expected.startStrata).subtracting(expected.endStrata)
            #expect(Set(run.extinctions.map(\.stratum)) == lost)
            if expected.name == "extinction" { #expect(!lost.isEmpty) }
        }
    }

    @Test func infiniteAllelesNeverRepeatsALabel() throws {
        let model = try #require(MutationModel(rate: 1, process: .infiniteAlleles))
        var rng = RMersenneTwister(seed: 1)
        #expect(model.mutate("T", largest: 0, labels: ["C", "T", "iam_1"], using: &rng) == "iam_2")
        #expect(model.mutate("098", largest: 102, labels: ["098", "102"], using: &rng) == "103")
    }

    @Test func unusableInputIsRejected() throws {
        let fixtures = try FixtureGenotypes.expected(Fixtures.self, from: "simulation_fixtures.json")
        #expect(PopulationSimulation(mating: .wrightFisher, selfingRate: 1.5) == nil)
        #expect(MutationModel(rate: -1, process: .stepwise) == nil)
        #expect(MutationModel(rate: 0.1, process: .finiteAlleles(states: 1)) == nil)
        #expect(MigrationEvent(Matrix(2, 2, 0.4)) == nil)
        let start = try pool(fixtures.cases[0].start, fixtures.cases[0].startStrata)
        let elsewhere = try event([[1, 0], [0, 1]], ["X", "Y"])
        var rng = RMersenneTwister(seed: 1)
        let simulation = try #require(PopulationSimulation(mating: .wrightFisher, migration: [elsewhere]))
        #expect(simulation.run(start, generations: 2, using: &rng) == nil)
        let missing = GenotypeMatrix(individuals: [Individual(name: "a")], loci: [Locus(name: "L")],
                                     columns: [MultiallelicColumn(codebook: AlleleCodebook(alleles: ["1"]), left: [0],
                                                                  right: [0])])
        #expect(GenotypePool(matrix: missing, strata: ["A"]) == nil)
    }
}
