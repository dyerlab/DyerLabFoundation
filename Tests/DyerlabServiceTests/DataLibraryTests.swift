//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataLibraryTests.swift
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

struct DataLibraryTests {

    private static let genotypes = """
        Population,Latitude,Longitude,L1,L2
        A,30.1,-112,1:2,3:3
        A,30.1,-112,1:1,3:4
        A,30.1,-112,2:2,3:4
        A,30.1,-112,1:2,4:4
        B,34.5,-111,1:2,3:3
        B,34.5,-111,1:1,3:4
        B,34.5,-111,2:3,4:4
        B,34.5,-111,1:3,
        """

    /// Runs a test on an empty library, with a folder outside it to import from.
    private func withLibrary(_ body: (DataLibrary, URL) async throws -> Void) async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("library"), outside = root.appendingPathComponent("outside")
        for url in [folder, outside] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        try await body(DataLibrary(folder: folder, workspace: root.appendingPathComponent("work")), outside)
    }

    private func write(_ text: String, _ name: String, in folder: URL) throws -> String {
        let url = folder.appendingPathComponent(name)
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    /// Runs a request and saves it, as an app does.
    @discardableResult
    private func run(_ capability: String, _ options: [String: JSONValue] = [:], on id: String = "d1",
                     in session: DataSession) async throws -> ServiceReply {
        let reply = try await session.service.run(capability, on: id, options: options)
        if let made = reply.dataset { try await session.add(made) }
        try await session.append(StoredRequest(dataset: id, prompt: capability, capability: capability,
                                               options: options,
                                               cards: [StoredCard(content: .result(reply.result),
                                                                  madeDataset: reply.dataset?.id)]))
        return reply
    }

    private func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    // MARK: - Importing

    @Test func importingWorksOutTheKindOfData() async throws {
        try await withLibrary { library, outside in
            let dataset = try ExampleDataset.arapatPopulations.load()
            let graph = try #require(PopulationGraphBuilder.estimate(from: dataset))
            let project = outside.appendingPathComponent("beetles.gstudio")
            try await ProjectStore.saveSnapshot(dataset: dataset, graph: graph,
                                                projectName: "Beetles", to: project)
            let before = try Data(contentsOf: project)
            for (path, kinds) in [(try write(Self.genotypes, "data.csv", in: outside), [DatasetKind.genotypes]),
                                  (try write("site,rain\nA,10\nB,20", "rain.csv", in: outside), [.table]),
                                  (project.path, [.genotypes, .graph])] {
                let (session, report) = try await library.importFile(at: path)
                #expect(await session.datasets.map(\.kind) == kinds)
                #expect(await session.problems.isEmpty)
                #expect(report.request.hasSuffix("as \(kinds[0].rawValue)"))
                #expect(try await session.requests().count == 1)
                #expect(try await session.close() == .unchanged)
            }
            #expect(try names(in: library.folder) == ["beetles.gstudio", "data.gstudio", "rain.gstudio"])
            #expect(try names(in: outside) == ["beetles.gstudio", "data.csv", "rain.csv"])
            #expect(try Data(contentsOf: project) == before)
            let files = try await library.files()
            #expect(files.map(\.name) == ["beetles", "data", "rain"])
            #expect(files.map { $0.datasets.map(\.kind) } == [[.genotypes, .graph], [.genotypes], [.table]])
        }
    }

    @Test func metadataIsListedAndInherited() async throws {
        try await withLibrary { library, outside in
            let path = try write(Self.genotypes, "data.csv", in: outside)
            let session = try await library.importFile(at: path).session
            try await session.updateMetadata(["species": "Araptus attenuatus", "local_only": "true", "funding": "NSF"])
            let kept = try await run("filter_populations", [
                "action": .string("keep"), "quantity": .string("latitude"), "comparison": .string("greater_than"),
                "value": .number(33),
            ], in: session)
            let made = try await library.makeFile(for: try #require(kept.dataset), from: session,
                                                  request: StoredRequest(dataset: "d1", prompt: "keep"))
            #expect(made.file.metadata["local_only"] == "true" && made.file.metadata["species"] == "Araptus attenuatus")
            #expect(made.file.metadata["funding"] == nil)
            try await session.close()

            // The second listing comes from the index.
            for _ in 1...2 {
                let file = try #require(try await library.files().first { $0.name == "data" })
                #expect(file.metadata["funding"] == "NSF" && file.metadata["source_file"] == "data.csv")
            }
            let index = library.workspace.appendingPathComponent("index.json")
            let old = try String(contentsOf: index, encoding: .utf8)
                .replacingOccurrences(of: "\"metadata\"", with: "\"m\"")
            try old.write(to: index, atomically: true, encoding: .utf8)
            #expect(try await library.files().first { $0.name == "data" }?.metadata["funding"] == "NSF")
        }
    }

    @Test func filteringLociMakesAFileAndLeavesTheFirstAlone() async throws {
        try await withLibrary { library, outside in
            let session = try await library.importFile(at: ExampleSource.arapatPath(in: outside)).session
            let reply = try await run("filter_loci", ["action": .string("keep"), "quantity": .string("MAF"),
                "comparison": .string("greater_than"), "value": .number(0.4)], in: session)
            #expect(reply.result.notes.contains { $0.text.contains("second most common") })
            let made = try await library.makeFile(for: try #require(reply.dataset), from: session,
                                                  request: StoredRequest(dataset: "d1", prompt: "filter")).file
            let first = await session.file, kept = try #require(reply.dataset?.profile.names[.loci]?.count)
            #expect(kept > 0 && kept < 8)
            #expect(made.url != first && FileManager.default.fileExists(atPath: made.url.path))
            try await session.close()
            for (url, count) in
                [(made.url, kept), (try #require(try await library.files().first { $0.url != made.url }).url, 8)] {
                let opened = try await library.connect(to: url), id = try #require(await opened.datasets.first).id
                #expect(try await opened.service.dataset(id).profile.names[.loci]?.count == count)
                try await opened.close()
            }
        }
    }

    @Test func aSecondImportGetsItsOwnName() async throws {
        try await withLibrary { library, outside in
            let path = try write(Self.genotypes, "data.csv", in: outside)
            for _ in 0..<2 { try await library.importFile(at: path).session.close() }
            #expect(try names(in: library.folder) == ["data 2.gstudio", "data.gstudio"])
        }
    }

    @Test func aFailedImportLeavesNothing() async throws {
        try await withLibrary { library, outside in
            for path in [outside.appendingPathComponent("none.csv").path, try write("x", "notes.docx", in: outside),
                         try write("not a database", "bad.gstudio", in: outside)] {
                await #expect(throws: (any Error).self) { try await library.importFile(at: path) }
            }
            #expect(try names(in: library.folder).isEmpty)
            #expect(try names(in: library.workspace).isEmpty)
        }
    }

    // MARK: - Connecting

    @Test func everythingIsThereAfterReconnecting() async throws {
        try await withLibrary { library, outside in
            let session = try await library.importFile(at: ExampleSource.arapatPath(in: outside)).session
            let kept = try #require(try await run("filter_populations", ["action": .string("keep"),
                "quantity": .string("latitude"), "comparison": .string("greater_than"), "value": .number(27),
            ], in: session).dataset)
            let graph = try #require(try await run("population_graph", on: kept.id, in: session).dataset)
            let distances = try #require(try await run("graph_distances", on: graph.id, in: session).dataset)
            let diversity = try await run("genetic_diversity", on: kept.id, in: session)
            #expect(try await session.close() == .published)
            #expect(try names(in: library.workspace).allSatisfy { UUID(uuidString: $0) == nil })

            let file = try #require(try await library.files().first)
            #expect(file.datasets.map(\.id) == ["d1", kept.id, graph.id, distances.id])
            #expect(file.datasets.map(\.source) == [.genotypes, .recipe, .columns, .columns])
            let again = try await library.connect(to: file.url)
            #expect(await again.problems.isEmpty)
            for old in [kept, graph, distances] {
                let new = try await again.service.dataset(old.id)
                #expect(new.profile == old.profile && new.provenance == old.provenance.map { old in
                    var old = old
                    old.date = new.provenance?.date ?? old.date
                    return old
                })
            }
            let restored = try #require(try await again.service.dataset(graph.id).content as? GraphSnapshot)
            let original = try #require(graph.content as? GraphSnapshot)
            #expect(restored.nodes == original.nodes.map { node in
                var node = node
                node.color = .gray
                return node
            })
            #expect(restored.edges.map(\.weight) == original.edges.map(\.weight))
            #expect(try await again.service.dataset(distances.id).content as? TableDataset
                    == distances.content as? TableDataset)
            // The same request gives the same answer, and new datasets don't reuse an id.
            let repeated = try await run("genetic_diversity", on: kept.id, in: again)
            #expect(repeated.result.tables == diversity.result.tables)
            let more = try #require(try await run("population_graph", in: again).dataset)
            #expect(!file.datasets.map(\.id).contains(more.id))
            #expect(try await again.requests().map(\.prompt) == ["Import arapat.csv", "filter_populations",
                "population_graph", "graph_distances", "genetic_diversity", "genetic_diversity", "population_graph"])
            try await again.close()
        }
    }

    /// A graph in its own file has what it needs without the genotypes, and can be compared with one in another.
    @Test func aGraphInItsOwnFileStandsAlone() async throws {
        try await withLibrary { library, outside in
            let parent = try await library.importFile(at: ExampleSource.arapatPath(in: outside)).session
            var files: [LibraryFile] = []
            for _ in 0..<2 {
                let reply = try await parent.service.run("population_graph", on: "d1")
                let record = try #require(reply.dataset)
                #expect(DataLibrary.needsOwnFile(record.profile.kind))
                files.append(try await library.makeFile(for: record, from: parent, request: StoredRequest(
                    dataset: "d1", prompt: "popgraph", cards: [StoredCard(content: .result(reply.result))])).file)
            }
            let summary = try #require(try await parent.service.run("population_summary", on: "d1").result.tables.first)
            let diversity = try #require(try await parent.service.run(
                "genetic_diversity", on: "d1", options: ["by": .string("population")]).result.tables.first)
            try await parent.close()
            try FileManager.default.removeItem(at: await parent.file)

            #expect(files.map(\.name) == ["arapat popgraph", "arapat popgraph 2"])
            #expect(try await library.files().map(\.parentID) == files.map(\.parentID) && files[0].parentID != nil)
            let session = try await library.connect(to: files[0].url)
            #expect(await session.problems.isEmpty)
            #expect(try await session.requests().map(\.prompt) == ["popgraph"])
            let graph = try #require(try await session.service.dataset("d1").content as? GraphSnapshot)
            #expect(graph.nodes.count == 39 && graph.nodes.allSatisfy {
                $0.latitude != nil && $0.longitude != nil && $0.categoricalAttributes.keys.contains("Cluster")
            })
            // The nodes agree with the genotypes' own tables.
            func values(_ table: ResultTable, _ column: String) throws -> [String: Double] {
                guard case .text(let names) = table.columns[0].values, case .numbers(let numbers)
                        = try #require(table.columns.first { $0.name == column }).values else { return [:] }
                return Dictionary(uniqueKeysWithValues: zip(names, numbers).compactMap { name, number in
                    name.flatMap { name in number.map { (name, $0) } }
                })
            }
            let sizes = try values(summary, "N"), latitudes = try values(summary, "latitude")
            for node in graph.nodes {
                #expect(node.continuousAttributes["N"] == sizes[node.name] && node.latitude == latitudes[node.name])
            }
            for statistic in ["A", "Ae", "Ho", "He"] {
                let expected = try values(diversity, statistic)
                #expect(!expected.isEmpty)
                for node in graph.nodes {
                    let value = try #require(node.continuousAttributes[statistic])
                    #expect(abs(value - (expected[node.name] ?? .nan)) < 1e-12)
                }
            }
            await session.service.borrow(try await library.dataset("d1", in: files[1].url), as: "other/d1")
            let congruence = try await run("graph_congruence", ["other": .string("other/d1")], in: session)
            #expect(!congruence.result.blocks.isEmpty)
            try await session.close()
        }
    }

    /// A condition on one request gives what filtering first would, keeps nothing, and is recorded.
    @Test func aConditionCanApplyToOneRequest() async throws {
        try await withLibrary { library, outside in
            let session = try await library.importFile(at: ExampleSource.arapatPath(in: outside)).session
            let service = session.service
            let north = RequestStep("filter_populations", options: [
                "action": .string("keep"), "quantity": .string("latitude"), "comparison": .string("greater_than"),
                "value": .number(27),
            ])
            let direct = try await service.run("genetic_diversity", on: "d1", after: [north])
            #expect(await service.datasets.map(\.id) == ["d1"] && direct.dataset == nil)
            #expect(direct.result.request.hasPrefix("Genetic diversity of arapat: latitude greater than 27"))
            #expect(direct.result.notes.first?.text.contains("adults kept") == true)
            #expect(direct.result.provenance?.steps.map(\.capability) == ["filter_populations"])
            let filtered = try #require(try await service.run(north.capability, on: "d1",
                                                              options: north.options).dataset)
            let second = try await service.run("genetic_diversity", on: filtered.id)
            #expect(direct.result.tables == second.result.tables && direct.result.tables[0].rowCount < 39)

            // A popgraph of part of the data, and the part itself, each go in a file of their own.
            let graph = try #require(try await service.run("population_graph", on: "d1", after: [north]).dataset)
            let request = StoredRequest(dataset: "d1", prompt: "")
            let made = try await library.makeFile(for: graph, from: session, request: request).file
            let part = try await library.makeFile(for: filtered, from: session, request: request).file
            #expect(made.name == "arapat, latitude greater than 27 popgraph")
            #expect(made.datasets[0].provenance?.steps.count == 1)
            #expect(part.datasets[0].source == .genotypes)
            #expect(try await library.dataset("d1", in: part.url).profile == filtered.profile)

            await #expect(throws: RequestProblem.self) {
                try await service.run("genetic_diversity", on: "d1",
                                      after: [RequestStep("genetic_structure", options: [:])])
            }
            try await session.close()
        }
    }

    /// Files saved before requests could have conditions still open.
    @Test func provenanceWithoutStepsIsRead() throws {
        let old = #"{"dataset":"d1","capability":"amova","arguments":{"values":{},"given":[]},"date":0}"#
        #expect(try JSONDecoder().decode(Provenance.self, from: Data(old.utf8)).steps.isEmpty)
    }

    @Test func theLibraryFileChangesOnlyWhenPublished() async throws {
        try await withLibrary { library, outside in
            let session = try await library.importFile(at: try write(Self.genotypes, "data.csv", in: outside)).session
            let file = await session.file
            let before = try Data(contentsOf: file)
            try await run("genetic_diversity", in: session)
            #expect(try Data(contentsOf: file) == before)
            #expect(try names(in: library.folder) == ["data.gstudio"])
            #expect(try await session.publish() == .published)
            #expect(try await session.publish() == .unchanged)
            #expect(try Data(contentsOf: file) != before)
            let published = try Data(contentsOf: file)
            #expect(try await session.close() == .unchanged)
            if let sample = ProcessInfo.processInfo.environment["DYERLAB_SAMPLE"] {
                try FileManager.default.copyItem(at: file, to: URL(fileURLWithPath: sample))
            }
            // Looking without asking anything changes nothing.
            #expect(try await library.connect(to: file).close() == .unchanged)
            #expect(try Data(contentsOf: file) == published)
        }
    }

    // MARK: - Trouble

    @Test func aFileChangedElsewhereIsKeptAsWell() async throws {
        try await withLibrary { library, outside in
            let path = try write(Self.genotypes, "data.csv", in: outside)
            let file = await (try library.importFile(at: path).session).fileAfterClosing()
            let mine = try await library.connect(to: file), theirs = try await library.connect(to: file)
            try await run("genetic_diversity", in: mine)
            try await run("hardy_weinberg", in: theirs)
            #expect(try await theirs.close() == .published)
            guard case .keptBoth(let other) = try await mine.close() else { Issue.record("replaced"); return }
            var prompts: [[String]] = []
            for url in [file, other] {
                let session = try await library.connect(to: url)
                prompts.append(try await session.requests().map(\.prompt))
                try await session.close()
            }
            #expect(prompts == [["Import data.csv", "hardy_weinberg"], ["Import data.csv", "genetic_diversity"]])
        }
    }

    @Test func workLeftByACrashIsRecovered() async throws {
        try await withLibrary { library, outside in
            let path = try write(Self.genotypes, "data.csv", in: outside)
            let file = await (try library.importFile(at: path).session).fileAfterClosing()
            var session: DataSession? = try await library.connect(to: file)
            try await run("genetic_diversity", in: try #require(session))
            // While it is in use it is left alone.
            #expect(await library.recover().isEmpty)
            session = nil
            let recovered = await library.recover()
            #expect(recovered.map(\.name) == ["data.gstudio"])
            #expect(try recovered.map { try $0.outcome.get() } == [.published])
            let again = try await library.connect(to: file)
            #expect(try await again.requests().map(\.prompt) == ["Import data.csv", "genetic_diversity"])
            #expect(await library.recover().isEmpty)
        }
    }

    @Test func aDamagedFileIsListedWithItsProblem() async throws {
        try await withLibrary { library, _ in
            _ = try write("not a database", "bad.gstudio", in: library.folder)
            let file = try #require(try await library.files().first)
            #expect(file.datasets.isEmpty && file.problem != nil)
        }
    }

    // MARK: - Results

    /// Every part of a result survives, including what JSON has no way to write.
    @Test func resultsSurviveBeingSaved() throws {
        let table = ResultTable([
            FigureColumn(name: "x", role: .x, values: .numbers([1.5, nil, .infinity, -.infinity, 1e-300])),
            FigureColumn(name: "when", values: .dates([Date(timeIntervalSince1970: 1e9), nil, nil, nil, nil])),
            FigureColumn(name: "word", values: .text(["a", nil, "é|\"", "", "NA"])),
        ], caption: "Values")
        let points = [PairwisePoint(from: "A", to: "B", x: 1, y: 2),
                      PairwisePoint(from: "A", to: "C", x: 3, y: .infinity)]
        let scatter = PairwiseScatter(xLabel: "km", yLabel: "cGD", series: [
            PairwiseSeries(name: "all", points: points, line: RegressionLine(intercept: 0.1, slope: 0.2)),
        ])
        let map = ResultMap([.init("A", latitude: 1, longitude: -2, size: 3), .init("B", latitude: 4, longitude: 5)],
                            edges: [.init(from: "A", to: "B")], sizeName: "He", caption: "Places")
        let network = ResultNetwork([.init("A", x: 1, y: -2, size: 3), .init("B", x: 4, y: 5)],
                                    edges: [.init(from: "A", to: "B")], sizeName: "x", caption: "Nodes")
        var result = ResultDocument("Title", [
            .text("Words"), .table(table), .plot(ResultPlot(table, form: .histogram(bins: 7), xLabel: "x")),
            .plot(ResultPlot(scatter, caption: "Pairs")), .map(map), .network(network),
        ], methods: "How", results: "What", notes: [.method("Note")])
        result.provenance = Provenance(dataset: "d1", capability: "amova", arguments: CapabilityArguments(
            values: ["n": .integer(3), "x": .number(2), "names": .list(["a"]), "on": .flag(true)], given: ["n"]))
        let copy = try JSONDecoder().decode(ResultDocument.self, from: JSONEncoder().encode(result))
        #expect(copy.tables == [table] && copy.provenance == result.provenance && copy.notes == [.method("Note")])
        #expect(copy.methods == "How" && copy.results == "What")
        guard case .plot(let plot) = copy.blocks[2], case .plot(let pairs) = copy.blocks[3],
              case .map(map) = copy.blocks[4], case .network(network) = copy.blocks[5] else {
            Issue.record("blocks changed"); return
        }
        #expect(plot == ResultPlot(table, form: .histogram(bins: 7), xLabel: "x")
                && pairs == ResultPlot(scatter, caption: "Pairs"))
    }

    @Test func aResultIsRemovedWithItsRequest() async throws {
        try await withLibrary { library, outside in
            let session = try await library.importFile(at: ExampleSource.arapatPath(in: outside)).session
            func card(_ title: String) -> StoredCard { StoredCard(content: .result(ResultDocument(title, []))) }
            let two = StoredRequest(dataset: "d1", prompt: "two", cards: [card("a"), card("b")])
            let one = StoredRequest(dataset: "d1", prompt: "one", cards: [card("c")])
            try await session.append(two)
            try await session.append(one)
            try await session.removeResult(two.cards[0].id, of: two.id)
            try await session.removeResult(one.cards[0].id, of: one.id)
            #expect(try await session.close() == .published)
            let again = try await library.connect(to: try #require(try await library.files().first).url)
            let left = try await again.requests()
            #expect(left.map(\.prompt) == ["Import arapat.csv", "two"] && left[1].cards.map(\.id) == [two.cards[1].id])
            try await again.close()
        }
    }

    @Test func hugeResultsAreShortened() {
        let table = ResultTable([FigureColumn(name: "x", values: .numbers(Array(repeating: 1, count: 1000)))])
        let short =
            ResultDocument("T", [.table(table), .plot(ResultPlot(table, form: .density))]).limited(toValues: 100)
        // A plot can't lose points, so it is left out, and a warning says so.
        #expect(short.tables.map(\.rowCount) == [100] && short.blocks.count == 1 && short.warnings.count == 2)
    }
}

private extension DataSession {
    /// Closes it and gives its library file.
    func fileAfterClosing() async -> URL {
        _ = try? await close()
        return file
    }
}

private extension ExampleSource {
    /// Copies the beetle genotypes to `arapat.csv`.
    static func arapatPath(in folder: URL) throws -> String {
        let url = folder.appendingPathComponent("arapat.csv")
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Sources/PopulationGenetics/ExampleData/arapat.csv").standardized
        try FileManager.default.copyItem(at: source, to: url)
        return url.path
    }
}
