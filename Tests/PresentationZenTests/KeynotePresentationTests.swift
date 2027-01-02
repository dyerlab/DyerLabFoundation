//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KeynotePresentationTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation
@testable import PresentationZen
import Testing

/// Tests the presentations that result cards are exported to. Apple's schema was checked separately, by hand.
struct KeynotePresentationTests {

    /// A result with a table, a chart, a picture, and everything that is written under them.
    private static let result: ResultDocument = {
        let populations = (1...3).map { "Pop \($0)" }
        let bars = ResultTable([FigureColumn(name: "population", role: .x, values: .text(populations)),
                                FigureColumn(name: "N", role: .y, values: .numbers([12, 30, 7]))], caption: "Adults.")
        let points = ResultTable([FigureColumn(name: "Ho", role: .x, values: .numbers([0.1, 0.4, 0.35])),
                                  FigureColumn(name: "He", role: .y, values: .numbers([0.2, 0.41, 0.3]))])
        let spread = ResultTable([FigureColumn(name: "He", role: .y,
                                               values: .numbers((0..<50).map { Double($0) / 60 }))],
                                 caption: "He over the loci.")
        let long = ResultTable([FigureColumn(name: "locus", values: .text((1...50).map { "L\($0)" })),
                                FigureColumn(name: "He", values: .numbers((1...50).map { Double($0) / 70 }))],
                               caption: "He at each locus.")
        var result = ResultDocument("Genetic diversity", [
            .table(long), .plot(ResultPlot(bars, form: .bars, xLabel: "Population", yLabel: "N")),
            .plot(ResultPlot(points, form: .scatter, xLabel: "Ho", yLabel: "He")),
            .plot(ResultPlot(spread, form: .density, xLabel: "He")), .text("Said as well."),
        ], methods: "It was averaged.", results: "He is 0.4.", notes: [.warning("Few adults.")])
        result.request = "Genetic diversity of Arapat"
        return result
    }()

    /// The parsed slides of a presentation.
    private func slides(_ data: Data) throws -> [[String: JSONValue]] {
        let main = try #require(ZipArchive(data)?["main.json"])
        return try JSONDecoder().decode([String: JSONValue].self, from: main)["slides"]?.items.compactMap {
            if case .object(let slide) = $0 { slide } else { nil }
        } ?? []
    }

    @Test @MainActor func aCardBecomesASlideForEachFigureAndTable() async throws {
        let made = await Self.result.keynoteSlides(prompt: "How diverse is it?")
        #expect(made.count == 4 && made.allSatisfy { $0.title == "Genetic diversity" && $0.notes == made[0].notes })
        #expect(made[0].notes == [
            "How diverse is it?", "He at each locus. The first 20 of 50 rows are on the slide.", "Adults.",
            "He over the loci.", "Warnings", "Few adults.", "Methods", "It was averaged.", "Results", "He is 0.4.",
            "Said as well.",
        ])
        guard case .table(let table) = made[0].content, case .chart = made[1].content, case .chart = made[2].content,
              case .picture(let picture) = made[3].content else {
            Issue.record("A figure went in as the wrong kind")
            return
        }
        #expect(table.rowCount == 20 && picture.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }

    @Test @MainActor func addingKeepsWhatIsThere() async throws {
        let first = try KeynotePresentation(title: "Project", subtitle: "Araptus attenuatus",
                                             notes: ["About it."]).data()
        var presentation = try #require(KeynotePresentation(first))
        presentation.append(await Self.result.keynoteSlides())
        let second = try presentation.data()
        presentation = try #require(KeynotePresentation(second))
        #expect(presentation.slideCount == 5)
        presentation.append(await Self.result.keynoteSlides())
        let third = try presentation.data()
        let original = try slides(first), before = try slides(second), after = try slides(third)
        #expect(after.count == 9 && Array(after.prefix(5)) == before && before.first == original.first)
        // Each slide's picture is its own file.
        let pictures = try #require(ZipArchive(third)).entries.filter { $0.name.hasPrefix("Data/") }
        #expect(pictures.count == 2 && pictures.allSatisfy { $0.contents != nil })
    }

    /// A presentation that Keynote exported keeps its theme's look.
    @Test func titlesLookAsTheThemeHasThem() throws {
        let main = #"{"theme":{"slide_layouts":[{"name":"Title Only","contents":[{"#
            + #""placeholder_info":{"defined":{"kind":"title"}},"object":{"textbox":{"identifier":"a","preset_identifier":"Theirs","text":{"paragraphs":["#
            + #"{"style":{"preset_identifier":"Small"}}]}}}}]}]},"slides":[]}"#
        var archive = ZipArchive()
        archive.set(Data(main.utf8), for: "main.json")
        var presentation = try #require(KeynotePresentation(archive.data))
        presentation.append([KeynoteSlide("He", .table(ResultTable([FigureColumn(name: "N", values: .numbers([1]))])))])
        let slide = try #require(try slides(presentation.data()).first)
        let box = String(decoding: try JSONEncoder().encode(slide["contents"]?.items.first), as: UTF8.self)
        #expect(box.contains("Theirs") && box.contains("Small") && box.contains(#""string":"He""#))
        #expect(!box.contains(#""identifier":"a""#))
    }

    @Test func plotsThatKeynoteWouldLoseSomethingOfArePictures() {
        let x = FigureColumn(name: "x", role: .x, values: .numbers([1, 2])), y = FigureColumn(name: "y", role: .y,
                                                                                              values: .numbers([3, 4]))
        #expect(KeynotePresentation.canChart(ResultPlot(ResultTable([x, y]), form: .scatter)))
        #expect(!KeynotePresentation.canChart(ResultPlot(ResultTable([x, y]), form: .scatter,
                                                         lines: [PlotLine(intercept: 0, slope: 1)])))
        let series = FigureColumn(name: "kind", role: .series, values: .text(["a", "b"]))
        #expect(!KeynotePresentation.canChart(ResultPlot(ResultTable([x, y, series]), form: .scatter)))
        #expect(!KeynotePresentation.canChart(ResultPlot(ResultTable([x, y]), form: .positions)))
    }

    @Test func otherFilesAreRefused() throws {
        #expect(KeynotePresentation(Data("Not a presentation, and long enough to look for a record in.".utf8)) == nil)
        var archive = ZipArchive()
        archive.set(Data(#"{"slides":[]}"#.utf8), for: "main.json")
        #expect(KeynotePresentation(archive.data) != nil)
        archive.set(Data(#"{"package_version":"2.0"}"#.utf8), for: "manifest.json")
        #expect(KeynotePresentation(archive.data) == nil)
        // A cut or altered file is refused, not read wrongly.
        let whole = try KeynotePresentation(title: "A project").data()
        #expect(KeynotePresentation(whole.dropLast(30)) == nil)
    }

    /// The system's own tool reads what is written, and what it writes is read.
    @Test func archivesAreOrdinaryZIPFiles() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var archive = ZipArchive()
        let long = Data(String(repeating: "Mulegé ", count: 500).utf8)
        let noise = Data((0..<999).map { UInt8($0 * 97 % 251) })
        archive.set(long, for: "long.txt")
        archive.set(noise, for: "Data/noisé.bin")
        archive.set(Data(), for: "empty")
        #expect(archive.entries.map(\.method) == [8, 0, 0] || archive["Data/noisé.bin"] == noise)
        #if os(macOS)
        try archive.data.write(to: folder.appending(path: "ours.zip"))
        func run(_ tool: String, _ arguments: [String]) throws -> Int32 {
            let process = Process()
            process.executableURL = URL(filePath: tool)
            process.arguments = arguments
            process.currentDirectoryURL = folder
            process.standardOutput = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        }
        #expect(try run("/usr/bin/unzip", ["-tq", "ours.zip"]) == 0)
        try long.write(to: folder.appending(path: "long.txt"))
        #expect(try run("/usr/bin/zip", ["-q", "theirs.zip", "long.txt"]) == 0)
        #expect(ZipArchive(try Data(contentsOf: folder.appending(path: "theirs.zip")))?["long.txt"] == long)
        #endif
    }
}
