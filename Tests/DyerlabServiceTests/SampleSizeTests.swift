//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SampleSizeTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PopulationGenetics
import PresentationZen
import Testing
@testable import DyerlabService

/// N, the number of individuals or genotypes, as what is shown and as what a statistic is shown against.
struct SampleSizeTests {

    /// A has 4 adults, one with no genotypes at all and one missing `L2`; B has 3, complete.
    private static let genotypes = """
        Population,ID,Latitude,Longitude,L1,L2
        A,1,30,-80,1:2,1:1
        A,2,30,-80,1:1,1:2
        A,3,30,-80,2:2,
        A,4,30,-80,,
        B,5,35,-80,1:2,1:2
        B,6,35,-80,1:1,1:1
        B,7,35,-80,1:2,2:2
        """

    private func service() async throws -> AnalysisService {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).csv")
        try Self.genotypes.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        let service = AnalysisService()
        _ = try await service.open(url.path)
        return service
    }

    private func plots(_ result: ResultDocument) -> [ResultPlot] {
        result.blocks.compactMap { if case .plot(let plot) = $0 { plot } else { nil } }
    }

    @Test func diversityAgainstNCountsThoseGenotyped() async throws {
        let service = try await service()
        func run(_ options: [String: JSONValue]) async throws -> ResultDocument {
            let defaults: [String: JSONValue] = ["statistics": .array([.string("He")]), "by": .string("sample_size")]
            return try await service.run("genetic_diversity", on: "d1",
                                         options: defaults.merging(options) { $1 }).result
        }
        let result = try await run(["output": .string("plot")]), plot = try #require(plots(result).first)
        #expect(plot.form == .scatter && plot.xLabel == "N, adults genotyped")
        #expect(plot.table.columns.first { $0.role == .x }?.values == .numbers([3, 3]))
        #expect(result.notes
            .contains(.method("Some genotypes are missing, so fewer than N adults were used at some loci.")))
        // At one locus, N is exact.
        let single = try await run(["output": .string("plot"), "loci": .array([.string("L2")])])
        #expect(plots(single)[0].table.columns.first { $0.role == .x }?.values == .numbers([2, 3]))
        #expect(single.notes.isEmpty)
        let table = try #require(try await run(["output": .string("table")]).tables.first)
        #expect(table.columns.map(\.name) == ["population", "N", "He"] && table.columns[1].values == .numbers([3, 3]))
        await #expect(throws: RequestProblem.self) { try await run(["output": .string("bars")]) }
        // The number sampled is still everyone.
        let sampled = try await service.run("population_summary", on: "d1").result.tables[0]
        #expect(sampled.columns[1].values == .numbers([4, 3]))
    }

    @Test func genotypesAreCountedAtEachLocus() async throws {
        let service = try await service()
        func run(_ options: [String: JSONValue], on id: String = "d1") async throws -> ResultDocument {
            try await service.run("locus_summary", on: id, options: options).result
        }
        let table = try await run(["by": .string("locus")]).tables[0]
        #expect(table.columns[1].values == .numbers([6, 5]))
        #expect(plots(try await run(["by": .string("locus"), "output": .string("plot")])).map(\.form) == [.bars])
        for by in ["position", "contig"] {
            await #expect(throws: RequestProblem.self) { try await run(["by": .string(by)]) }
        }
        let content = try #require(try await service.dataset("d1").content as? ImportedDataset)
        let places = try #require(DecorationTable(header: ["locus", "contig", "position"],
                                                  rows: [["L1", "7", "900"], ["L2", "7", "200"]]))
        let placed = await service.add(try content.decorated(with: places).dataset, name: "placed").id
        let plot = try #require(plots(try await run(["by": .string("position")], on: placed)).first)
        #expect(plot.form == .positions && plot.yLabel == "N")
        #expect(try await run(["by": .string("position")], on: placed).notes.map(\.text)
                == ["N is the number of adults genotyped at a locus, of 7."])
        #expect(plot.table.columns.map(\.values) == [.text(["L2", "L1"]), .numbers([200, 900]), .numbers([5, 6])])
        let contigs = try await run(["by": .string("contig")], on: placed).tables[0]
        #expect(contigs.columns.map(\.values) == [.text(["7"]), .numbers([2]), .numbers([5.5])])
    }
}
