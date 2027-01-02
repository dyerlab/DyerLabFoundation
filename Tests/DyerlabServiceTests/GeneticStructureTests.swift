//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticStructureTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PopulationGenetics
import PresentationZen
import Testing
@testable import DyerlabService

/// Tests the one capability that offers every statistic of differentiation, and the names it had before.
struct GeneticStructureTests {

    private func run(_ id: String = "genetic_structure", options: [String: JSONValue] = [:]) async throws
        -> ResultDocument {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        return try await service.run(id, on: "d1", options: options).result
    }

    private func numbers(_ name: String, in table: ResultTable?) throws -> [Double?] {
        guard case .numbers(let values)? = table?.columns.first(where: { $0.name == name })?.values else {
            throw RequestProblem("No column \(name)")
        }
        return values
    }

    @Test func theDefaultIsATestOfPhiST() async throws {
        let result = try await run()
        #expect(result.title == "Differentiation")
        #expect(result.tables.first?.caption.contains("Φ_ST") == true)
        #expect(result.tables.first?.caption.contains("999 permutations") == true)
    }

    /// The request line is where a misread request shows, so it gives what was used, not how it is chosen.
    @Test func theRequestLineGivesTheValuesUsed() async throws {
        let overall = try await run().request
        #expect(overall.contains("by: overall (default) · output: table (default)"))
        #expect(overall.contains("permutations: 999 (default)"))
        let byLocus = try await run(options: ["statistics": .string("gst")])
        #expect(byLocus.request.contains("statistics: gst · by: locus (default)"))
        #expect(byLocus.request.contains("permutations: 0 (default)"))
        #expect(byLocus.request.contains("heterozygosity: nei_chesser (default)"))
        #expect(byLocus.provenance?.arguments.given == ["statistics"])
    }

    @Test func byLocusTheDefaultIsPhiSTWithoutATest() async throws {
        let table = try await run(options: ["by": .string("locus")]).tables.first
        // Eight loci, then all of them together.
        #expect(try numbers("Φ_ST", in: table).count == 9)
        #expect(table?.columns.contains { $0.name == "Gst" || $0.name == "P" } == false)
    }

    @Test func statisticsWithoutComponentsCanBeGivenOverall() async throws {
        let names: [JSONValue] = [.string("dest"), .string("gst_prime")]
        let overall = try await run(options: ["statistics": .array(names), "by": .string("overall"),
                                              "permutations": .integer(19)]).tables.first
        let byLocus = try await run(options: ["statistics": .array(names), "permutations": .integer(19)]).tables.first
        let values = try numbers("value", in: overall)
        #expect(values.count == 2)
        #expect(try values[0] == numbers("Dest", in: byLocus).last)
        #expect(try numbers("P", in: overall).allSatisfy { $0 != nil })
        let inbreeding = try await run(options: ["statistics": .string("f_is"), "by": .string("overall")]).tables.first
        #expect(inbreeding?.columns.map(\.name) == ["statistic", "value"])
    }

    @Test func oneValueCannotBePlotted() async throws {
        await #expect(throws: RequestProblem.self) {
            try await run(options: ["by": .string("overall"), "output": .string("density")])
        }
    }

    /// Most of arapat's loci have many alleles, where Gst can't be large.
    @Test(arguments: ["table", "density"])
    func gstWarnsAboutManyAlleles(output: String) async throws {
        let result = try await run(options: ["statistics": .string("gst"), "output": .string(output)])
        #expect(result.markdown().contains("Gst is flagged at"))
        let overall = try await run(options: ["statistics": .string("gst"), "by": .string("overall"),
                                     "permutations": .integer(0)])
        #expect(overall.markdown().contains("Gst is flagged at"))
    }

    // MARK: - Earlier names

    @Test func earlierNamesGiveWhatTheyDid() async throws {
        let amova = try await run("amova", options: ["statistic": .string("theta"), "permutations": .integer(19)])
        let theta = try await run(options: ["statistics": .string("theta"), "permutations": .integer(19)])
        #expect(amova.tables == theta.tables && amova.provenance?.capability == "genetic_structure")
        let table = try await run("differentiation_by_locus").tables.first
        for name in ["Gst", "G′st", "Dest"] { #expect(try numbers(name, in: table).count == 9) }
        let distances = try await run("genetic_distances", options: ["measure": .string("nei")])
        #expect(distances.provenance?.capability == "genetic_distance")
    }

    @Test func savedRecordsReadInCurrentTerms() throws {
        let saved = Provenance(dataset: "d1", capability: "amova", arguments: CapabilityArguments(
            values: ["statistic": .text("theta"), "permutations": .integer(99)], given: ["statistic"]))
        let current = CapabilityCatalog.standard.current(saved)
        #expect(current.capability == "genetic_structure" && current.arguments.given == ["statistics"])
        #expect(current.arguments.values == ["statistics": .list(["theta"]), "permutations": .integer(99)])
        #expect(CapabilityCatalog.standard[id: "amova"]?.description.id == "genetic_structure")
        #expect(!CapabilityCatalog.standard.capabilities.map(\.description.id).contains("amova"))
    }

    /// A filter saved when `phi_st` was of gene copies must choose the same loci now.
    @Test func savedChoicesKeepTheirMeaning() throws {
        let filter = CapabilityArguments(values: ["quantity": .text("phi_st"), "value": .number(0.5)])
        let saved = Provenance(dataset: "d1", steps: [Provenance.Step(capability: "filter_loci", arguments: filter)],
                               capability: "genetic_structure",
                               arguments: CapabilityArguments(values: ["statistics": .list(["phi_st", "theta"])]))
        let current = CapabilityCatalog.standard.current(saved)
        #expect(current.steps[0].arguments.text("quantity") == "phi_st_gene_copies")
        #expect(current.arguments.list("statistics") == ["phi_st_gene_copies", "theta"])
    }

    /// In a new request `phi_st` is the default statistic.
    @Test func phiSTInANewRequestIsOfGenotypes() async throws {
        let named = try await run(options: ["statistics": .string("phi_st"), "permutations": .integer(0)])
        #expect(named.provenance?.arguments.list("statistics") == ["phi_st_genotypes"])
        #expect(named.tables == (try await run(options: ["permutations": .integer(0)])).tables)
    }

    @Test func everyRenameLeadsToACapability() {
        let ids = Set(CapabilityCatalog.standard.capabilities.map(\.description.id))
        #expect(RenamedCapability.standard.allSatisfy { ids.contains($0.current) && !ids.contains($0.id) })
    }
}
