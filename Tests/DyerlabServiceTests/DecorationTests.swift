//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DecorationTests.swift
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

/// Adding facts from a CSV to genotypes and graphs, and deleting them.
struct DecorationTests {

    /// Genotypes without coordinates, as one chromosome's file has them.
    private static let genotypes = """
        Population,ID,chr1_10,chr1_20
        North Creek,101,1:2,3:3
        North Creek,102,1:1,3:4
        North Creek,103,2:2,3:4
        North Creek,104,1:2,4:4
        South,105,1:2,3:3
        South,106,1:1,3:4
        South,107,2:3,4:4
        South,108,1:3,3:4
        East,110,1:1,3:4
        East,111,1:3,4:4
        East,112,2:2,3:3
        Unknown,109,1:3,3:3
        """

    private func withSession(_ text: String = genotypes,
                             _ body: (DataLibrary, DataSession, (String) throws -> String) async throws -> Void)
        async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("library")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        func write(_ text: String) throws -> String {
            let url = root.appendingPathComponent("\(UUID().uuidString).csv")
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url.path
        }
        let library = DataLibrary(folder: folder, workspace: root.appendingPathComponent("work"))
        let session = try await library.importFile(at: try write(text), named: "data").session
        try await body(library, session, write)
    }

    private func genotypes(in session: DataSession) async throws -> ImportedDataset {
        try #require(try await session.service.dataset("d1").content as? ImportedDataset)
    }

    @Test func populationsAreLocatedAndDescribed() async throws {
        try await withSession { library, session, write in
            // Case and spaces needn't agree, a quoted cell may hold a comma, and a code keeps its zeros.
            let path = try write("""
                \u{FEFF}Population,Latitude,Longitude,elevation,basin,code\r
                NorthCreek,38.5,-77.1,120,"Upper, west",007\r
                South,36.25,-78,15.5,Lower,012\r
                Elsewhere,1,1,1,None,1\r
                """)
            let before = try await genotypes(in: session)
            let (record, report) = try await session.decorate("d1", withFileAt: path)
            #expect(record.profile.counts[.locatedPopulations] == 2)
            #expect(report.notes.contains(.result("Not in the table: East, Unknown.")))
            #expect(report.notes.contains(.result("Only in the table, so not used: Elsewhere.")))
            _ = try await session.close()

            let again = try await library.connect(to: await session.file)
            let after = try await genotypes(in: again)
            #expect(after.matrix.individuals.map(\.id) == before.matrix.individuals.map(\.id))
            #expect(after.matrix.individuals.map(\.latitude) == [38.5, 38.5, 38.5, 38.5, 36.25, 36.25, 36.25, 36.25,
                                                                     nil, nil, nil, nil])
            #expect(after.attributes["North Creek"] == StratumAttributes(numbers: ["elevation": 120],
                                                                         text: ["basin": "Upper, west", "code": "007"]))
            for locus in 0..<2 {
                #expect(after.matrix.frequencies(atLocus: locus, over: Array(0..<12)).frequencies()
                        == before.matrix.frequencies(atLocus: locus, over: Array(0..<12)).frequencies())
            }
            let summary = try #require(try await again.service.run("population_summary", on: "d1").result.tables.first)
            #expect(summary.columns.map(\.name).suffix(3) == ["basin", "code", "elevation"])
            try await again.close()
        }
    }

    @Test func populationsAreChosenByTheirFacts() async throws {
        try await withSession { _, session, write in
            _ = try await session.decorate("d1", withFileAt: try write(
                "Population,elevation,basin,zone\nNorth Creek,120,Upper,1\nSouth,15,Lower,2\nEast,40,Lower,2"))
            let service = session.service
            func names(_ capability: String, _ options: [String: JSONValue]) async throws -> [String]? {
                try await service.run(capability, on: "d1", options: options).dataset?.profile.names[.populations]
            }
            let high: [String: JSONValue] = ["action": .string("keep"), "quantity": .string("Elevation"),
                                             "comparison": .string("greater_than"), "value": .number(20)]
            #expect(try await names("filter_populations", high) == ["East", "North Creek"])
            #expect(try await names("filter_populations",
                                    high.merging(["action": .string("remove")]) { $1 }) == ["South"])
            #expect(try await names("filter_populations", ["action": .string("keep"), "quantity": .string("zone"),
                                                           "comparison": .string("equal_to"), "value": .integer(2)])
                    == ["East", "South"])
            let lower: [String: JSONValue] = ["grouping": .string("basin"), "groups": .string("Lower")]
            #expect(try await names("select_groups", lower.merging(["action": .string("keep")]) { $1 })
                    == ["East", "South"])
            #expect(try await names("select_groups", lower.merging(["action": .string("remove")]) { $1 })
                    == ["North Creek"])
            // One without the fact is said to be gone, not silently dropped.
            let result = try await service.run("filter_populations", on: "d1", options: high).result
            #expect(result.notes == [.result("Removed because they have no elevation: Unknown.")])
            // The part keeps the facts, so conditions can follow one another.
            let step = RequestStep("filter_populations", options: high)
            #expect(try await service.run("population_summary", on: "d1", after: [
                step, RequestStep("select_groups", options: lower.merging(["action": .string("keep")]) { $1 }),
            ]).result.tables.first?.rowCount == 1)
            for (key, value) in [("quantity", "rain"), ("quantity", "basin")] {
                await #expect(throws: RequestProblem.self) {
                    try await names("filter_populations", high.merging([key: .string(value)]) { $1 })
                }
            }
            try await session.close()
        }
    }

    /// Larger strata can be chosen too, and a group of one can't pass for a group of another.
    @Test func strataAreGroups() async throws {
        let service = AnalysisService()
        let arapat = try await service.open(example: .arapat)
        let groupings = try #require(arapat.profile.names[.populationGroupings])
        #expect(groupings == ["Species", "Cluster"])
        let kept = try await service.run("select_groups", on: arapat.id, options: [
            "action": .string("keep"), "grouping": .string("Cluster"), "groups": .array([.string("SBP-C")]),
        ])
        let part = try #require(kept.dataset?.content as? ImportedDataset)
        // Its 18 beetles share every population with another cluster, so only they are kept, not whole populations.
        #expect(part.populationGroups(in: "Cluster") == ["SBP-C"] && part.matrix.individualCount == 18)
        #expect(kept.result.notes.first?.text.hasPrefix("Populations with only some") == true)
        await #expect(throws: RequestProblem.self) {
            try await service.run("select_groups", on: arapat.id, options: [
                "action": .string("keep"), "grouping": .string("Species"), "groups": .array([.string("SBP-C")]),
            ])
        }
    }

    /// Statistics by locus are placed on contigs once the loci have positions, and can be seen as a density.
    @Test func lociAreShownAlongContigs() async throws {
        let service = AnalysisService()
        let source = try #require(try await service.open(example: .arapat).content as? ImportedDataset)
        await #expect(throws: RequestProblem.self) {
            try await service.run("genetic_diversity", on: "d1", options: ["by": .string("position")])
        }
        // Two contigs, out of order, and one locus left without a position.
        let names = source.matrix.loci.map(\.name)
        let rows = names.dropLast().enumerated().map { index, name in
            [name, index % 2 == 0 ? "2" : "10", "\(9_000_000 - index * 1_000_000)"]
        }
        let table = try #require(DecorationTable(header: ["locus", "chromosome", "position"], rows: rows))
        let placed = await service.add(try source.decorated(with: table).dataset, name: "placed")
        #expect(placed.profile.names[.contigs] == ["2", "10"] && placed.profile.counts[.locatedLoci] == 7)

        // The summary says where the loci are, contig by contig.
        let summary = try await service.run("locus_summary", on: placed.id).result
        #expect(text(summary) == "8 loci on 2 contigs. 7 of them have map positions in base pairs (bp).")
        let columns = summary.tables[0].columns
        #expect(columns[0].values == .text(["2", "10", "unknown"]) && columns[1].values == .numbers([4, 3, 1]))
        #expect(columns[2].values == .numbers([4, 3, 0]) && columns[3].values == .numbers([3e6, 4e6, nil]))
        #expect(columns[5].values == .numbers([2e6, 2e6, nil]) && summary.notes.isEmpty)

        func plots(_ result: ResultDocument) -> [ResultPlot] {
            result.blocks.compactMap { if case .plot(let plot) = $0 { plot } else { nil } }
        }
        func numbers(_ column: FigureColumn?) -> [Double?] {
            if case .numbers(let values)? = column?.values { values } else { [] }
        }
        let he = try await service.run("genetic_diversity", on: placed.id, options: [
            "by": .string("position"), "statistics": .string("He"),
        ]).result
        #expect(plots(he).map(\.xLabel) == ["Contig 2", "Contig 10"])
        #expect(he.notes == [.result("1 locus isn’t shown because it has no position.")])
        #expect(await he.images().count == 2)
        let first = try #require(plots(he).first)
        #expect(first.form == .positions && numbers(first.table.columns[1]) == [3e6, 5e6, 7e6, 9e6])
        // The last locus in the file with an even index comes first on the contig.
        let column = source.matrix.frequencies(atLocus: 6, over: source.adultOrdinals)
        #expect(numbers(first.table.columns[2])[0] == DiversityType.He.value(of: column))

        // Differentiation has the values its table has, and its multilocus value.
        func gst(_ output: String) async throws -> ResultDocument {
            try await service.run("genetic_structure", on: placed.id, options: [
                "statistics": .string("gst"), "output": .string(output),
            ]).result
        }
        let byLocus = numbers(try await gst("table").tables[0].columns.first { $0.name == "Gst" })
        let density = try await gst("density")
        #expect(byLocus.count == 9 && plots(density).map(\.form) == [.density])
        #expect(numbers(plots(density)[0].table.columns[1]) == byLocus.dropLast().filter { $0 != nil })
        #expect(numbers(density.tables[0].columns.first { $0.name == "multilocus" }) == [byLocus[8]])
        // By contig, each value is drawn over its own contig.
        let contigs = try #require(plots(try await gst("contig")).first)
        #expect(contigs.form == .violins && contigs.table.columns[1].values
                == .text(Array(repeating: "2", count: 4) + Array(repeating: "10", count: 3)))
        #expect(numbers(contigs.table.columns[2]) == [0, 2, 4, 6, 1, 3, 5].map { byLocus[$0] })
        let along = try await gst("position")
        #expect(plots(along).count == 2 && numbers(plots(along)[0].table.columns[2])[0] == byLocus[6])
    }

    /// Many loci are shown as a whole before a row for each.
    @Test func manyLociAreShownAsAWhole() async throws {
        var random = RMersenneTwister(seed: 1)
        let rows = (0..<40).map { index in
            ["P\(index / 20)", "\(index)"] + (0..<30).map { _ in
                "\(random.unifRand() < 0.5 ? 1 : 2):\(random.unifRand() < 0.5 ? 1 : 2)"
            }
        }
        let header = ["Population", "ID"] + (1...30).map { "L\($0)" }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).csv")
        try ([header] + rows).map { $0.joined(separator: ",") }.joined(separator: "\n")
            .write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        let service = AnalysisService()
        _ = try await service.open(url.path)
        for (id, options, table) in [
            ("genetic_diversity", ["by": JSONValue.string("locus"), "statistics": .string("Ae")], ("output", "table")),
            ("genetic_structure", ["statistics": .string("gst"), "permutations": .integer(19)], ("output", "table")),
            ("hardy_weinberg", [:], ("table", "locus")),
        ] {
            let short = try await service.run(id, on: "d1", options: options).result
            guard case .plot = short.blocks.first else { Issue.record("\(id) has no plot"); continue }
            let long = try await service.run(id, on: "d1", options: options.merging([
                table.0: .string(table.1),
            ]) { $1 }).result
            // The density and summary, then the same table that can be asked for alone.
            #expect(try #require(long.tables.first).rowCount >= 30 && long.blocks.count == 1, "\(id)")
            #expect(short.blocks.count == 3 && short.tables.last?.columns == long.tables[0].columns, "\(id)")
        }
        // The summary counts what the table lists.
        func column(_ name: String, _ output: String) async throws -> [Double?] {
            let result = try await service.run("genetic_structure", on: "d1", options: [
                "statistics": .string("gst"), "permutations": .integer(19), "output": .string(output),
            ]).result
            guard case .numbers(let values)? = result.tables.first?.columns.first(where: { $0.name == name })?.values
            else {
                throw RequestProblem("no \(name)")
            }
            return values
        }
        let p = try await column("P (Gst)", "table")
        #expect(try await column("multilocus P", "density") == [p[30]])
        #expect(try await column("loci with P < 0.05", "density") == [Double(p.dropLast().count { ($0 ?? 1) < 0.05 })])
    }

    /// The text a result opens with.
    private func text(_ result: ResultDocument) -> String? {
        if case .text(let text)? = result.blocks.first { text } else { nil }
    }

    @Test func lociAreSummarizedByKind() async throws {
        let service = AnalysisService()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).csv")
        try """
            Population,ID,two,three,one,rare
            A,1,1:2,1:2,1:1,1:1
            A,2,1:1,3:3,1:1,1:1
            B,3,2:2,1:3,1:1,1:1
            B,4,,2:2,1:1,1:2
            """.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        _ = try await service.open(url.path)
        let result = try await service.run("locus_summary", on: "d1").result, tables = result.tables
        #expect(text(result) == "4 loci, with no contigs recorded. No map positions are recorded.")
        #expect(tables.count == 2)
        #expect(tables[0].columns[0].values == .text(["biallelic", "multiallelic", "monomorphic"]))
        #expect(tables[0].columns[1].values == .numbers([2, 1, 1])
                && tables[0].columns[2].values == .numbers([50, 25, 25]))
        #expect(tables[0].columns.last?.values == .numbers([87.5, 100, 100]))
    }

    @Test func populationsAreMappedByTheirProperties() async throws {
        try await withSession { _, session, write in
            let service = session.service
            await #expect(throws: RequestProblem.self) { try await service.run("population_map", on: "d1") }
            _ = try await session.decorate("d1", withFileAt: try write("""
                Population,latitude,longitude,elevation
                North Creek,40,-75,120
                South,30,-80,15
                East,35,-70,
                """))
            func map(_ size: String?) async throws -> (map: ResultMap, notes: [String]) {
                let result = try await service.run("population_map", on: "d1",
                                                   options: size.map { ["size": .string($0)] } ?? [:]).result
                guard case .map(let map)? = result.blocks.first else { throw RequestProblem("no map") }
                return (map, result.notes.map(\.text))
            }
            let plain = try await map(nil), missing = "Not on the map because they have no coordinates: Unknown."
            #expect(plain.map.places == [.init("East", latitude: 35, longitude: -70),
                                         .init("North Creek", latitude: 40, longitude: -75),
                                         .init("South", latitude: 30, longitude: -80)])
            #expect(plain.map.sizeName == nil && plain.notes == [missing])
            #expect(try await map("N").map.places.map(\.size) == [3, 4, 4])
            let elevation = try await map("elevation")
            #expect(elevation.map.places.map(\.size) == [nil, 120, 15])
            #expect(elevation.notes == [missing, "Drawn pale because they have no elevation: East."])
            // The circles show the values the diversity table has.
            let table = try #require(try await service.run("genetic_diversity", on: "d1", options: [
                "statistics": .array([.string("He")]), "by": .string("population"),
            ]).result.tables.first)
            guard case .numbers(let he)? = table.columns.last?.values else { Issue.record("no He"); return }
            #expect(try await map("He").map.places.map(\.size) == Array(he.prefix(3)))
            await #expect(throws: RequestProblem.self) { try await map("rainfall") }
            try await session.close()
        }
    }

    @Test func aGraphIsDecoratedByItselfOrByItsGenotypes() async throws {
        let facts = "node,lat,lon,elevation\nTwo,31,-110,5\nOne,30,-111,7\n"
        let node = { GraphSnapshot.NodeRecord(id: UUID(), name: $0, size: 1) }
        let nodes = [node("One"), node("Two")]
        let graph = GraphSnapshot(nodes: nodes, edges: [
            GraphSnapshot.EdgeRecord(fromNode: nodes[0].id, toNode: nodes[1].id, weight: 2),
        ])
        let (result, report) = try graph.decorated(with: try #require(DecorationTable(csv: facts)))
        #expect(result.nodes.map(\.latitude) == [30, 31] && result.nodes.map(\.longitude) == [-111, -110])
        #expect(result.nodes.map { $0.continuousAttributes["elevation"] } == [7, 5])
        #expect(result.edges.map(\.weight) == [2] && report.tables.count == 1)

        try await withSession { library, session, write in
            let path = try write("""
                Population,Latitude,Longitude,elevation
                North Creek,38.5,-77.1,120
                South,36,-78,15
                East,37,-76,40
                """)
            _ = try await session.decorate("d1", withFileAt: path)
            let made = try await session.service.run("population_graph", on: "d1").dataset
            let content = try #require(made?.content as? GraphSnapshot)
            #expect(content.nodes.map { $0.continuousAttributes["elevation"] } == [40, 120, 15])
            // A graph in its own file is decorated there, and stays so.
            let file = try await library.makeFile(for: try #require(made), from: session, request: StoredRequest(
                dataset: "d1", prompt: "")).file
            let child = try await library.connect(to: file.url)
            _ = try await child.decorate("d1", withFileAt: try write("site,rain\nSouth,900\nNorth Creek,800"))
            try await child.close()
            let kept = try await library.dataset("d1", in: file.url).content as? GraphSnapshot
            #expect(kept?.nodes.map { $0.continuousAttributes["rain"] } == [nil, 800, 900])
            #expect(kept?.nodes.map(\.latitude) == [37, 38.5, 36])
            try await session.close()
        }
    }

    @Test func individualsAndLociAreFoundByName() async throws {
        try await withSession { _, session, write in
            _ = try await session.decorate("d1", withFileAt: try write(
                "Locus,Chromosome,Location\nchr1_20,chr1,20\nchr1_10,chr1,10\nchr2_5,chr2,5"))
            _ = try await session.decorate("d1", withFileAt: try write(
                "ID,Population,lat,long\n101,North Creek,38.1,-77\n102,North Creek,38.2,-77\n109,Unknown,40,-75"))
            let data = try await genotypes(in: session)
            #expect(data.matrix.loci.map(\.location) == [10, 20] && data.matrix.loci.map(\.contig) == ["chr1", "chr1"])
            #expect(data.matrix.individuals.map(\.latitude) == [38.1, 38.2] + Array(repeating: nil, count: 9) + [40])
            #expect(data.attributes.isEmpty)
            try await session.close()
        }
    }

    /// Nothing changes when a table can't be used.
    @Test(arguments: [
        "Population,Latitude,Longitude\nSouth,4012345,-78", "Population,Latitude\nSouth,36",
        "Population,Latitude,Longitude\nSouth,36,-78\nSouth,37,-78", "Population,Latitude,Longitude\nWest,36,-78",
        "Population,Latitude,Longitude\nSouth,36N,78W", "Population\nSouth", "", "Locus,Position\nchr1_10,1.5",
        "ID,weight\n101,5",
    ])
    func unusableTables(csv: String) async throws {
        try await withSession { _, session, write in
            let path = try write(csv)
            await #expect(throws: RequestProblem.self) { try await session.decorate("d1", withFileAt: path) }
            let data = try await genotypes(in: session)
            #expect(data.matrix.individuals.allSatisfy { $0.latitude == nil } && data.attributes.isEmpty)
            #expect(data.matrix.loci.allSatisfy { $0.location == 0 })
            try await session.close()
        }
    }

    @Test func importingKeepsWhatPopulationsShare() async throws {
        let text = """
            Population,ID,elevation,weight,L1,L2,L3
            A,1,100,3,1:2,1:1,3:3
            A,2,100,4,1:1,1:2,3:4
            B,3,250,5,2:2,2:2,4:4
            """
        try await withSession(text) { library, session, _ in
            try await session.close()
            let data = try await library.dataset("d1", in: await session.file).content as? ImportedDataset
            // Weight differs within a population, so it isn't a fact about one.
            #expect(data?.attributes == ["A": StratumAttributes(numbers: ["elevation": 100]),
                                         "B": StratumAttributes(numbers: ["elevation": 250])])
            #expect(data?.matrix.loci.map(\.name) == ["L1", "L2", "L3"])
        }
    }

    @Test func deletingRemovesADatasetOrTheFile() async throws {
        try await withSession { library, session, write in
            let path = try write("Population,Latitude,Longitude\nNorth Creek,38.5,-77.1\nSouth,36,-78")
            _ = try await session.decorate("d1", withFileAt: path)
            let table = try #require(try await session.service.run("genetic_distance", on: "d1",
                                                                        options: ["measure": .string("nei")]).dataset)
            try await session.add(table)
            try await session.append(StoredRequest(dataset: table.id, prompt: "list it"))
            await #expect(throws: RequestProblem.self) { try await session.remove("d1") }
            try await session.remove(table.id)
            try await session.close()

            let file = await session.file
            #expect(try await library.files().first?.datasets.map(\.id) == ["d1"])
            let place = try await library.trash(file)
            #expect(try await library.files().isEmpty)
            if let place { try? FileManager.default.removeItem(at: place) }
        }
    }
}
