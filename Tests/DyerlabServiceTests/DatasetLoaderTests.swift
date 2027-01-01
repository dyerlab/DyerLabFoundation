//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetLoaderTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import PopulationGenetics
import PresentationZen
import Testing
@testable import DyerlabService

struct DatasetLoaderTests {

    /// A new empty folder.
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Writes a project holding the arapat genotypes and their graph.
    private func project(in folder: URL, metadata: [String: String] = [:]) async throws -> URL {
        let url = folder.appendingPathComponent("beetles.gstudio")
        let dataset = try ExampleDataset.arapatPopulations.load()
        let graph = try #require(PopulationGraphBuilder.estimate(from: dataset))
        try await ProjectStore.saveSnapshot(dataset: dataset, graph: graph, projectName: "Beetles", metadata: metadata,
                                            to: url)
        return url
    }

    @Test func projectsOpenWithoutChanging() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = try await project(in: folder)
        let before = try Data(contentsOf: url)
        let service = AnalysisService(access: FileAccess(folders: [folder], opensLocalOnlyProjects: false))
        let opened = try await service.open(url.path).datasets
        #expect(opened.map(\.name) == ["Beetles", "Beetles graph"])
        #expect(opened.map(\.profile.kind) == [.genotypes, .graph])
        #expect(opened[0].profile.counts[.individuals] == 363 && opened[1].profile.counts[.nodes] == 39)
        #expect(try Data(contentsOf: url) == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["beetles.gstudio"])
    }

    @Test func projectsMarkedLocalAreRefusedByAServerOnly() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = try await project(in: folder, metadata: [ProjectStore.MetadataKey.localOnly: "true"])
        let server = AnalysisService(access: FileAccess(folders: [folder], opensLocalOnlyProjects: false))
        await #expect(throws: RequestProblem.self) { try await server.open(url.path) }
        #expect(await server.datasets.isEmpty)
        #expect(try await AnalysisService().open(url.path).datasets.count == 2)
    }

    @Test func onlyAllowedFoldersCanBeRead() async throws {
        let allowed = try folder(), other = try folder()
        defer { for url in [allowed, other] { try? FileManager.default.removeItem(at: url) } }
        for url in [allowed, other] {
            try "x,y\n1,2\n3,4\n".write(to: url.appendingPathComponent("t.csv"), atomically: true, encoding: .utf8)
        }
        try FileManager.default.createSymbolicLink(at: allowed.appendingPathComponent("link.csv"),
                                                   withDestinationURL: other.appendingPathComponent("t.csv"))
        let sibling = URL(fileURLWithPath: allowed.path + "-more", isDirectory: true)
        try FileManager.default.createDirectory(at: sibling, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: sibling) }
        try "x\n1\n".write(to: sibling.appendingPathComponent("t.csv"), atomically: true, encoding: .utf8)

        let service = AnalysisService(access: FileAccess(folders: [allowed], opensLocalOnlyProjects: false))
        #expect(try await service.open(allowed.path + "/t.csv").datasets[0].profile.counts[.rows] == 2)
        for path in [other.path + "/t.csv", allowed.path + "/link.csv", sibling.path + "/t.csv", "/etc/passwd",
                     allowed.path + "/../" + other.lastPathComponent + "/t.csv"] {
            await #expect(throws: RequestProblem.self, "\(path)") { try await service.open(path) }
        }
        let none = AnalysisService(access: FileAccess(folders: [], opensLocalOnlyProjects: false))
        await #expect(throws: RequestProblem.self) { try await none.open(allowed.path + "/t.csv") }
        await #expect(throws: RequestProblem.self) { try await service.open(allowed.path + "/missing.csv") }
    }

    @Test func csvIsReadAsWhatItHolds() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let genotypes = folder.appendingPathComponent("g.csv"), table = folder.appendingPathComponent("t.csv")
        try """
        Site,ID,Latitude,Longitude,L1,L2
        A,1,30.1,-110,1:1,3:4
        A,2,30.1,-110,1:2,
        B,3,31.2,-111,2:2,4:4
        B,4,31.2,-111,1:2,3:3
        """.write(to: genotypes, atomically: true, encoding: .utf8)
        try "site,mass,length\na,1.5,2\nb,2.5,3\nc,,4\n".write(to: table, atomically: true, encoding: .utf8)
        let service = AnalysisService()
        let first = try await service.open(genotypes.path)
        let profile = first.datasets[0].profile
        #expect(profile.kind == .genotypes && profile.names[.loci] == ["L1", "L2"])
        #expect(profile.names[.populations] == ["A", "B"] && profile.counts[.locatedPopulations] == 2)
        #expect(first.notes.contains { $0.contains("L1, L2") })
        let second = try await service.open(table.path).datasets[0].profile
        #expect(second.kind == .table && second.counts[.rows] == 3)
        #expect(second.names[.numericColumns] == ["mass", "length"])
        // Asked for, genotypes can be read as a table.
        #expect(try await service.open(genotypes.path, format: .table).datasets[0].profile.kind == .table)
        // Loci can be named.
        let named = try await service.open(genotypes.path, columns: GenotypeColumns(loci: ["L2"]))
        #expect(named.datasets[0].profile.names[.loci] == ["L2"])
    }

    @Test(arguments: ExampleSource.allCases) func examplesLoad(example: ExampleSource) throws {
        #expect(!(try example.load().content.profile.counts.isEmpty))
    }
}
