//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisServiceTests.swift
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
import Synchronization
import Testing
@testable import DyerlabService

struct AnalysisServiceTests {

    /// The message a request is refused with.
    private func refusal(_ service: AnalysisService, _ id: String, on dataset: String = "d1",
                         _ options: [String: JSONValue]) async -> String {
        do {
            _ = try await service.run(id, on: dataset, options: options)
            return "it ran"
        } catch { return error.localizedDescription }
    }

    // MARK: - Checking requests

    @Test func requestsAreCheckedBeforeAnythingRuns() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        #expect(await refusal(service, "nothing", [:]).contains("no “nothing”"))
        #expect(await refusal(service, "genetic_structure", on: "d9", [:]).contains("d1 (arapat, genotypes)"))
        #expect(await refusal(service, "graph_summary", [:]).contains("graph dataset"))
        #expect(await refusal(service, "genetic_diversity", ["stat": .string("He")]).contains("statistics, by, loci"))
        #expect(await refusal(service, "genetic_diversity", ["by": .string("region")]).contains("population_and_locus"))
        #expect(await refusal(service, "allele_frequencies", ["loci": .string("LTSR")]).contains("LTRS"))
        #expect(await refusal(service, "genetic_structure", ["permutations": .string("lots")]).contains("permutations"))
        #expect(await refusal(service, "genetic_structure", ["permutations": .integer(-1)]).contains("permutations"))
        #expect(await refusal(service, "admixture", [:]).contains("clusters"))
        #expect(await service.datasets.count == 1)
    }

    @Test func synonymsAndDefaultsAreShown() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let reply = try await service.run("genetic_diversity", on: "arapat", options: [
            "statistics": .string("gene diversity"), "by": .string("markers"),
        ])
        #expect(reply.result.request == "Genetic diversity of arapat · statistics: He · by: locus · loci: all loci "
                + "(default) · output: plots across loci or positions, otherwise a table (default)")
        #expect(reply.result.provenance?.dataset == "d1" && reply.id == "r1")
        #expect(try await service.result("r1").request == reply.result.request)
    }

    /// Without a partition, diversity is the distribution over loci; with one, a value for each of its groups.
    @Test func diversityFollowsThePartition() async throws {
        let service = AnalysisService()
        let dataset = try #require(try await service.open(example: .arapat).content as? ImportedDataset)
        func run(_ options: [String: JSONValue]) async throws -> ResultDocument {
            try await service.run("genetic_diversity", on: "d1", options: options.merging([
                "statistics": .string("Ae"),
            ]) { $1 }).result
        }
        let result = try await run([:])
        guard case .plot(let plot) = result.blocks.first, case .numbers(let drawn) = plot.table.columns[1].values,
              case .numbers(let mean)? = result.tables.first?.columns.first(where: { $0.name == "mean" })?.values else {
            Issue.record("no density and summary"); return
        }
        let pooled = dataset.matrix.loci.indices.compactMap {
            DiversityType.Ae.value(of: dataset.matrix.frequencies(atLocus: $0, over: dataset.adultOrdinals))
        }
        #expect(plot.form == .density && drawn.compactMap(\.self) == pooled)
        #expect(abs(try #require(mean[0]) - pooled.reduce(0, +) / Double(pooled.count)) < 1e-12)
        // The table of loci has the same values.
        guard case .numbers(let byLocus)? = try await run(["by": .string("locus")]).tables.first?.columns[1].values
        else {
            Issue.record("no loci"); return
        }
        #expect(byLocus.compactMap(\.self) == pooled)
        #expect(try await run(["output": .string("table")]).blocks.count == 1)
        #expect(try await run(["output": .string("plot")]).tables.isEmpty)
        // Too few loci for a density still give their summary.
        let few = try await run(["loci": .array([.string("LTRS")])])
        #expect(few.blocks.count == 1 && few.notes.first?.text.contains("too few") == true)

        let clusters = try #require(try await run(["by": .string("cluster")]).tables.first)
        #expect(clusters.columns.map(\.name) == ["Cluster", "adults", "Ae"] && clusters.rowCount == 5)
        guard case .numbers(let adults) = clusters.columns[1].values else { return }
        #expect(adults.compactMap(\.self).reduce(0, +) == Double(dataset.adultOrdinals.count))
        #expect(try await run(["by": .string("Cluster"), "output": .string("plot")]).tables.isEmpty)
        #expect(try #require(try await run(["by": .string("population")]).tables.first).rowCount == 39)
    }

    /// A plot by a partition shows every locus's value, and their means are the table's.
    @Test func groupsAreDrawnAsViolins() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        func run(_ id: String, _ options: [String: JSONValue]) async throws -> ResultDocument {
            try await service.run(id, on: "d1", options: options).result
        }
        func plot(_ result: ResultDocument) throws -> ResultPlot {
            guard case .plot(let plot)? = result.blocks.first else { throw RequestProblem("no plot") }
            return plot
        }
        func means(_ plot: ResultPlot) throws -> [String: Double] {
            guard case .text(let names) = try #require(plot.table.columns.first { $0.role == .x }).values,
                  case .numbers(let values) = try #require(plot.table.columns.first { $0.role == .y }).values
            else { return [:] }
            return Dictionary(grouping: zip(names, values).map { ($0 ?? "", $1 ?? .nan) }) { $0.0 }
                .mapValues { $0.reduce(0) { $0 + $1.1 } / Double($0.count) }
        }
        for by in ["population", "Cluster"] {
            let options = ["by": JSONValue.string(by), "statistics": .string("Ae")]
            let result = try await run("genetic_diversity", options.merging(["output": .string("plot")]) { $1 })
            let violins = try plot(result), drawn = try means(violins)
            #expect(violins.form == .violins && result.blocks.count == 1)
            let table = try #require(try await run("genetic_diversity", options).tables.first)
            guard case .text(let names) = table.columns[0].values,
                  case .numbers(let values)? = table.columns.first(where: { $0.name == "Ae" })?.values else { return }
            #expect(names.count == drawn.count)
            for (name, value) in zip(names, values) {
                #expect(abs(try #require(drawn[name ?? ""]) - (value ?? .nan)) < 1e-12)
            }
            #expect(try plot(try await run("genetic_diversity",
                                           options.merging(["output": .string("bars")]) { $1 })).form
                    == .bars)
            #expect(await result.images().count == 1)
        }
        // One locus has one value in each population, and so does N.
        #expect(try plot(try await run("genetic_diversity", [
            "by": .string("population"), "output": .string("plot"), "loci": .array([.string("LTRS")]),
            "statistics": .string("Ae"),
        ])).form == .bars)
        #expect(try plot(try await run("population_summary", ["output": .string("plot")])).form == .bars)
        #expect(try plot(try await run("population_summary", [
            "output": .string("plot"), "by": .string("latitude"),
        ])).form == .scatter)
        #expect(try await run("population_summary", ["by": .string("Cluster")]).tables[0].rowCount == 5)
        await #expect(throws: RequestProblem.self) {
            try await run("genetic_diversity", ["output": .string("bars")])
        }
    }

    @Test func descriptionsMakeValidSchemas() throws {
        for capability in CapabilityCatalog.standard.capabilities {
            let description = capability.description
            #expect(description.id.wholeMatch(of: /[a-z_]{1,64}/) != nil)
            guard case .object(let schema) = description.inputSchema,
                  case .object(let properties)? = schema["properties"],
                  case .array(let required)? = schema["required"] else {
                Issue.record("\(description.id) has no schema")
                continue
            }
            #expect(properties.count == description.parameters.count + 1 && required.contains(.string("dataset")))
            // Every default must itself be a value the option accepts.
            let profile = DatasetProfile(kind: description.accepts, counts: [:], names: [:])
            for parameter in description.parameters {
                if case .uses(let value) = parameter.whenOmitted {
                    #expect((try? parameter.settle(value.json, for: profile)) == value,
                            "\(description.id).\(parameter.name)")
                }
            }
        }
    }

    // MARK: - Results

    @Test func resultsAreTheAnalysesOwn() async throws {
        let service = AnalysisService()
        let data = try await service.open(example: .arapat)
        let dataset = try #require(data.content as? ImportedDataset)
        let reply = try await service.run("genetic_structure", on: "d1", options: ["statistics": .string("Fst"),
                                                                                   "permutations": .integer(99)])
        let level = try #require(StructureOptions(dataset: dataset, sample: .adults).defaultLevel)
        let direct = try #require(StructureAnalysis(
            spec: StructureSpec(statistic: .theta, level: level, permutations: 99, seed: 1), dataset: dataset)?.run())
        guard case .table(let table)? = reply.result.blocks.first else { throw RequestProblem("No table") }
        #expect(table.columns == ResultTable(direct.dataTable, headers: StructureResult.columnHeaders).columns)
        // The caption says what the table shows, and the Methods how it was done.
        let summary = StructureSpec.Statistic.theta.summary
        #expect(direct.legend.hasPrefix(table.caption.prefix(30)) && !table.caption.contains(summary))
        #expect(reply.result.methods.contains(summary))
        #expect(reply.result.results == direct.report.results)
    }

    /// gstudio 1.17.0 on the arapat data: `genetic_structure(mode = "Gst")`, `genetic_diversity(mode = "He")` averaged
    /// over loci, and the nodes, edges and components of `population_graph(arapat, "Population")`.
    @Test func resultsMatchGstudio() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        func column(_ name: String, _ reply: ServiceReply) throws -> [Double?] {
            let table = try #require(reply.result.tables.first)
            guard case .numbers(let values)? = table.columns.first(where: { $0.name == name })?.values else {
                throw RequestProblem("No column \(name)")
            }
            return values
        }
        let gst = try column("Gst", try await service.run("genetic_structure", on: "d1", options: [
            "statistics": .string("gst"), "heterozygosity": .string("gstudio"),
        ]))
        for (value, expected) in zip(gst, [0.5362487, 0.4346319, 0.4283958, 0.5586146, 0.4998695, 0.2885950,
                                           0.7068416, 0.3043863, 0.4537614]) {
            #expect(abs(try #require(value) - expected) < 1e-6)
        }
        let diversity = try await service.run("genetic_diversity", on: "d1",
                                              options: ["statistics": .string("He"), "by": .string("population")])
        let he = try column("He", diversity)
        guard case .text(let names)? = diversity.result.tables.first?.columns.first?.values else { return }
        for (name, expected) in [("101", 0.3681500), ("32", 0.2960820), ("Aqu", 0.4062899)] {
            let row = try #require(names.firstIndex(of: name))
            #expect(abs(try #require(he[row]) - expected) < 1e-6)
        }
        let graph = try column("value", try await service.run("population_graph", on: "d1"))
        #expect(graph.prefix(4) == [39, 71, 4, 25])
    }

    @Test func requestsLeadFromOneDatasetToAnother() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let north = try await service.run("filter_populations", on: "d1", options: [
            "action": .string("drop"), "quantity": .string("latitude"),
            "comparison": .string("south of"), "value": .number(26),
        ])
        let kept = try #require(north.dataset)
        #expect(kept.id == "d2" && kept.provenance?.capability == "filter_populations")
        let populations = try #require(kept.profile.counts[.populations])
        #expect(populations == 21)
        let graph = try #require(try await service.run("population_graph", on: kept.id).dataset)
        #expect(graph.profile.counts[.nodes] == populations && graph.profile.counts[.locatedNodes] == populations)
        let edges = try await service.run("edge_contortion", on: graph.id)
        #expect(edges.result.provenance?.dataset == "d3")
        // The original hasn't changed.
        #expect(try await service.dataset("d1").profile.counts[.populations] == 39)
        try await service.close("d2")
        #expect(await service.datasets.map(\.id) == ["d1", "d3"])
    }

    @Test func distanceMatricesFeedTheMantelTest() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let genetic = try #require(try await service.run("genetic_distance", on: "d1",
                                                         options: ["measure": .string("nei")]).dataset)
        let ground = try #require(try await service.run("genetic_distance", on: "d1",
                                                        options: ["measure": .string("km")]).dataset)
        let mantel = try await service.run("mantel_test", on: genetic.id, options: ["predictor": .string(ground.id)])
        let direct = try await service.run("genetic_isolation", on: "d1", options: ["measure": .string("nei")])
        func r(_ reply: ServiceReply) -> Double? {
            guard let table = reply.result.tables.first,
                  case .numbers(let values) = table.columns[1].values
            else { return nil }
            return values[0]
        }
        let expected = try #require(r(direct))
        #expect(abs(try #require(r(mantel)) - expected) < 1e-12)
        #expect(await refusal(service, "mantel_test", on: genetic.id, ["predictor": .string("d1")]).contains("table"))
    }

    /// One value for each population, seen together.
    @Test func diversityCanBeADensityAcrossPopulations() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        func run(_ output: String?, by: String = "population") async throws -> ResultDocument {
            var options: [String: JSONValue] = ["statistics": .string("Fis"), "by": .string(by)]
            options["output"] = output.map(JSONValue.string)
            return try await service.run("genetic_diversity", on: "d1", options: options).result
        }
        let table = try #require(try await run("table").tables.first)
        guard case .numbers(let expected)? = table.columns.last?.values else { throw RequestProblem("No Fis") }
        for output in ["density", "distribution"] {
            let result = try await run(output)
            guard case .plot(let plot)? = result.blocks.first,
                  case .numbers(let drawn)? = plot.table.columns.last?.values
            else { throw RequestProblem("No density") }
            #expect(plot.form == .density && drawn == expected.filter { $0?.isFinite == true })
            #expect(result.tables.first?.columns.contains { $0.name == "populations" } == true)
        }
        // Without a partition, it is across loci, with a plot too.
        guard case .plot? = try await run(nil, by: "none").blocks.first else { throw RequestProblem("No density") }
        await #expect(throws: RequestProblem.self) { try await run("density", by: "latitude") }
    }

    /// "Fis ~ Ho" has a point for each locus, or each population, that agrees with the tables.
    @Test(arguments: [nil, "locus", "population", "Species"] as [String?])
    func oneStatisticCanBePlottedAgainstAnother(by: String?) async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        func run(_ options: [String: JSONValue]) async throws -> ResultDocument {
            let by = by.map { ["by": JSONValue.string($0)] } ?? [:]
            return try await service.run("genetic_diversity", on: "d1", options: options.merging(by) { $1 }).result
        }
        func numbers(_ column: FigureColumn?) throws -> [Double?] {
            guard case .numbers(let values)? = column?.values else { throw RequestProblem("No numbers") }
            return values
        }
        let result = try await run(["statistics": .string("Fis"), "against": .string("Ho")])
        guard case .plot(let plot)? = result.blocks.first else { throw RequestProblem("No plot") }
        #expect(result.blocks.count == 1 && plot.form == .scatter && plot.table.columns.map(\.role) == [.label, .x, .y])
        #expect(plot.xLabel == DiversityType.Ho.name && plot.yLabel == DiversityType.Fis.name)
        let table = try #require(try await run(["statistics": .string("Fis"), "against": .string("Ho"),
                                                "output": .string("table")]).tables.first)
        let ho = try numbers(table.columns[1]), fis = try numbers(table.columns[2])
        let kept = ho.indices.filter { ho[$0]?.isFinite == true && fis[$0]?.isFinite == true }
        #expect(try numbers(plot.table.columns[1]) == kept.map { ho[$0] })
        #expect(try numbers(plot.table.columns[2]) == kept.map { fis[$0] })
        #expect(result.notes.isEmpty == (kept.count == ho.count))
        if by != nil {
            // The same values as when each is asked for alone.
            let alone = try #require(try await run(["statistics": .array([.string("Ho"), .string("Fis")]),
                                                    "output": .string("table")]).tables.last)
            #expect(try numbers(alone.columns.first { $0.name == "Fis" }) == fis)
        }
        for bad: [String: JSONValue] in [["statistics": .string("Ho")], ["output": .string("density")]] {
            await #expect(throws: RequestProblem.self) { try await run(["against": .string("Ho")].merging(bad) { $1 }) }
        }
        await #expect(throws: RequestProblem.self) {
            try await service.run("genetic_diversity", on: "d1", options: [
                "statistics": .string("Fis"), "against": .string("Ho"), "by": .string("latitude")])
        }
    }

    /// The null distribution stays with the result, and survives saving.
    @Test func testedStructureKeepsItsNullDistribution() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let result = try await service.run("genetic_structure", on: "d1",
                                           options: ["permutations": .integer(99)]).result
        // The variance table comes first and is complete, though these loci have missing genotypes.
        guard case .table(let table)? = result.exhibits.first else { throw RequestProblem("No table") }
        #expect(table.columns.map(\.name).prefix(4) == ["Source", "df", "SS", "MS"])
        guard case .numbers(let df) = table.columns[1].values, case .numbers(let ms) = table.columns[3].values else {
            throw RequestProblem("df and MS aren’t numbers")
        }
        #expect(df.allSatisfy { $0 != nil } && ms.compactMap(\.self).count == 2)
        guard case .permutations(let null)? = result.blocks.last else { throw RequestProblem("No null distribution") }
        #expect(null.values.count == 99 && null.total == 99 && null.statisticLabel == "Φ_ST")
        let read = try JSONDecoder().decode(ResultDocument.self, from: JSONEncoder().encode(result))
        guard case .permutations(let saved)? = read.blocks.last else { throw RequestProblem("Not saved") }
        #expect(saved == null)
        #expect(result.markdown().contains("of 99 permutations"))
        guard case .text? = result.limited(toValues: 50).blocks.last else { throw RequestProblem("Not shortened") }
        let untested = try await service.run("genetic_structure", on: "d1",
                                             options: ["permutations": .integer(0)]).result
        #expect(untested.blocks.count == 1)
    }

    // MARK: - Running

    @Test func requestsReportProgressAndStop() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let progress = Progress()
        _ = try await service.run("genetic_structure", on: "d1", options: ["permutations": .integer(99)]) {
            progress.add($0)
        }
        #expect(!progress.values.isEmpty && progress.values.allSatisfy { (0...1).contains($0) })

        let request = Task {
            try await service.run("genetic_structure", on: "d1", options: ["permutations": .integer(99_999)])
        }
        try await Task.sleep(for: .milliseconds(200))
        // The service still answers while an analysis runs.
        #expect(await service.datasets.count == 1)
        request.cancel()
        await #expect(throws: CancellationError.self) { try await request.value }
    }

    @Test func structureIsShownBeforeItIsTestedAndCanFinishEarly() async throws {
        let service = AnalysisService()
        _ = try await service.open(example: .arapat)
        let updates = Mutex<[CapabilityUpdate]>([]), stop = StopSignal()
        let reply = try await service.run("genetic_structure", on: "d1", options: ["permutations": .integer(99_999)],
                                          stop: stop, updates: { update in
            updates.withLock { $0.append(update) }
            if case .permuted = update { stop.stop() }
        })
        let shown = updates.withLock { $0 }
        guard case .estimated(let estimate, let test)? = shown.first else { throw RequestProblem("No estimates") }
        let values = shown.dropFirst().flatMap { if case .permuted(let values) = $0 { values } else { [Double]() } }
        #expect(test.total == 99_999 && test.statisticLabel == "Φ_ST" && test.values.isEmpty)
        #expect(estimate.tables.first?.columns.first { $0.name == "statistic" }
                == reply.result.tables.first?.columns.first { $0.name == "statistic" })
        // The result says how many permutations it is really based on.
        #expect(!values.isEmpty && values.count < 99_999)
        #expect(reply.result.provenance?.arguments.integer("permutations") == values.count)
        #expect(reply.result.notes.contains { $0.kind == .warning && $0.text.contains("of 99,999 permutations") })
        #expect(reply.result.methods.contains(values.count.formatted()))
    }

    /// Analyses that report no progress stop too, rather than running on unseen.
    @Test(arguments: [("admixture", ["clusters": JSONValue.integer(6), "starts": .integer(100)]),
                      ("edge_support", ["bootstraps": .integer(9999)])])
    func longAnalysesStopSoonAfterCancelling(capability: String, options: [String: JSONValue]) async throws {
        let service = AnalysisService()
        let data = try await service.open(example: .arapat)
        let request = Task { try await service.run(capability, on: data.id, options: options) }
        try await Task.sleep(for: .milliseconds(300))
        let cancelled = ContinuousClock.now
        request.cancel()
        await #expect(throws: CancellationError.self) { try await request.value }
        #expect(ContinuousClock.now - cancelled < .seconds(10))
    }

    /// Collects progress.
    private final class Progress: @unchecked Sendable {
        private let lock = NSLock()
        private var all: [Double] = []
        var values: [Double] { lock.withLock { all } }
        func add(_ value: Double) { lock.withLock { all.append(value) } }
    }
}
