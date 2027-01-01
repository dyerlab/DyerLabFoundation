//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentTests.swift
//  PopulationGeneticsTests
//
//  The assignment and exclusion tests, multilocus assignment and match probabilities against gstudio
//  (Fixtures/generate_assignment_fixtures.R).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Matrix
@testable import PopulationGenetics

struct AssignmentTests {

    struct Assigned: Decodable {
        let F: Double, minFreq: Double, leaveOneOut: Bool
        let assigned: [String?], posterior: [Double?]
    }
    struct Excluded: Decodable {
        let F: Double, minFreq: Double, leaveOneOut: Bool, nsim: Int, seed: UInt64
        let logLik: [Double?], p: [Double?]
    }
    struct Multilocus: Decodable {
        let individual: Int, F: Double, minFreq: Double
        let strata: [String], logLik: [Double], posterior: [Double]
    }
    struct Match: Decodable {
        let profile: Int, theta: Double, relationship: String, minFreq: Double
        let loci: [String], probability: [Double]
    }
    struct Fixtures: Decodable {
        let assignment: [Assigned], exclusion: [Excluded], multilocus: [Multilocus], matches: [Match]
    }

    private func load() throws -> (Fixtures, GenotypeMatrix, [String]) {
        let (matrix, populations) = try FixtureGenotypes.load("arapat")
        return (try FixtureGenotypes.expected(Fixtures.self, from: "assignment_fixtures.json"), matrix, populations)
    }

    @Test func assignmentsMatchGstudio() throws {
        let (fixtures, matrix, populations) = try load()
        for expected in fixtures.assignment {
            let test = try #require(AssignmentAnalysis(
                matrix: matrix, strata: populations,
                model: GenotypeProbability(inbreeding: expected.F, minimumFrequency: expected.minFreq),
                leavesOneOut: expected.leaveOneOut))
            let run = try #require(test.perform())
            #expect(run.outcome.individuals.map(\.assigned) == expected.assigned)
            for (row, posterior) in zip(run.outcome.individuals, expected.posterior) {
                #expect(abs((row.posterior ?? -1) - (posterior ?? -1)) < 1e-10)
            }
            #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
        }
    }

    @Test func exclusionMatchesGstudioDrawForDraw() throws {
        let (fixtures, matrix, populations) = try load()
        for expected in fixtures.exclusion {
            let test = try #require(ExclusionAnalysis(
                matrix: matrix, strata: populations,
                model: GenotypeProbability(inbreeding: expected.F, minimumFrequency: expected.minFreq),
                leavesOneOut: expected.leaveOneOut))
            let run = try #require(test.perform(options: AnalysisOptions(iterations: expected.nsim,
                                                                         seed: expected.seed)))
            for (i, row) in run.outcome.individuals.enumerated() {
                #expect(abs((row.logLikelihood ?? 1) - (expected.logLik[i] ?? 1)) < 1e-10, "individual \(i)")
                #expect(abs((row.pValue ?? -1) - (expected.p[i] ?? -1)) < 1e-12, "individual \(i)")
            }
            #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
        }
    }

    @Test func multilocusAssignmentMatchesGstudio() throws {
        let (fixtures, matrix, populations) = try load()
        let reference = try #require(ReferenceFrequencies(matrix: matrix, strata: populations))
        for expected in fixtures.multilocus {
            let model = try #require(GenotypeProbability(inbreeding: expected.F, minimumFrequency: expected.minFreq))
            let rows = try #require(reference.assignment(
                of: GenotypeProfile(matrix: matrix, individual: expected.individual), model: model))
            #expect(rows.count == expected.strata.count)
            for (i, row) in rows.enumerated() {
                #expect(abs(row.logLikelihood - expected.logLik[i]) < 1e-10)
                #expect(abs(row.posterior - expected.posterior[i]) < 1e-10)
            }
            #expect(rows.first?.stratum == expected.strata.first)
        }
    }

    @Test func aStratumLackingAnAlleleIsExcludedWithoutAMinimum() throws {
        let (_, matrix, populations) = try load()
        let reference = try #require(ReferenceFrequencies(matrix: matrix, strata: populations))
        let model = try #require(GenotypeProbability(minimumFrequency: 0))
        let rows = try #require(reference.assignment(of: GenotypeProfile(matrix: matrix, individual: 0), model: model))
        #expect(rows.last?.logLikelihood == -.infinity && rows.last?.posterior == 0)
        #expect(abs(rows.reduce(0) { $0 + $1.posterior } - 1) < 1e-12)
        let unknown = GenotypeProfile(entries: [.init(locus: "nowhere", first: "1", second: "2")])
        #expect(reference.assignment(of: unknown, model: model) == nil)
    }

    @Test func matchProbabilitiesMatchGstudio() throws {
        let (fixtures, matrix, _) = try load()
        let reference = try #require(ReferenceFrequencies(matrix: matrix))
        let first = GenotypeProfile(matrix: matrix, individual: 0)
        let odd = GenotypeProfile(entries: first.entries.map {
            $0.locus == "LTRS" ? .init(locus: "LTRS", first: "01", second: "77") : $0
        })
        let profiles = [first, GenotypeProfile(matrix: matrix, individual: 199), odd]
        let relationships: [String: GeneticRelationship] = [
            "unrelated": .unrelated, "full-sib": .fullSib, "half-sib": .halfSib, "parent-child": .parentChild,
            "first-cousin": .firstCousin]
        for expected in fixtures.matches {
            let relationship = try #require(relationships[expected.relationship])
            let analysis = try #require(MatchProbabilityAnalysis(
                profile: profiles[expected.profile], reference: reference, coancestry: expected.theta,
                relationship: relationship, minimumFrequency: expected.minFreq))
            let run = try #require(analysis.perform())
            #expect(run.outcome.loci.map(\.locus) == expected.loci)
            for (value, r) in zip(run.outcome.loci.map(\.probability) + [run.outcome.statistic], expected.probability) {
                #expect(abs(value - r) <= 1e-12 * max(r, 1e-300))
            }
            #expect(analysis.notes.isEmpty == (expected.profile != 2))
            #expect(!run.report.methods.contains("{") && !run.report.results.contains("{"))
        }
        #expect(MatchProbabilityAnalysis(profile: first, reference: reference, coancestry: 0.01,
                                         relationship: .fullSib) == nil)
    }

    @Test func settingsAreChecked() throws {
        let (_, matrix, populations) = try load()
        #expect(GenotypeProbability(inbreeding: 1.1) == nil)
        #expect(GenotypeProbability(minimumFrequency: 1) == nil)
        #expect(AssignmentAnalysis(matrix: matrix, strata: Array(populations.dropLast())) == nil)
        #expect(ExclusionAnalysis(matrix: matrix, strata: populations)?.run(options: .init(iterations: 0)) == nil)
    }
}
