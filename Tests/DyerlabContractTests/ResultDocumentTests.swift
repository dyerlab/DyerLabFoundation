//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocumentTests.swift
//  DyerlabContractTests
//
//  How a result is read, in order, and how it survives being saved.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import Testing
@testable import DyerlabContract

struct ResultDocumentTests {

    /// Values with a group each.
    private static let table = ResultTable([
        FigureColumn(name: "population", role: .x, values: .text((0..<40).map { $0 < 20 ? "A" : "B" })),
        FigureColumn(name: "He", role: .y, values: .numbers((0..<40).map { 0.5 + 0.3 * sin(Double($0)) })),
    ], caption: "He in each population.")

    /// Saves a result and reads it again.
    private func copy(_ result: ResultDocument) throws -> ResultDocument {
        try JSONDecoder().decode(ResultDocument.self, from: JSONEncoder().encode(result))
    }

    /// Reads a result from JSON with these fields besides its title.
    private func read(_ fields: String) throws -> ResultDocument {
        let text = "{\"title\": \"T\", \"request\": \"\", \(fields)}"
        return try JSONDecoder().decode(ResultDocument.self, from: Data(text.utf8))
    }

    // MARK: - Order

    @Test func partsAreReadInOrder() throws {
        let plot = ResultPlot(Self.table, form: .violins, yLabel: "He")
        let result = ResultDocument("Title", [.table(Self.table), .plot(plot)],
                                    methods: "How it was done.", results: "He is 0.5 (P < 0.001). It varies.",
                                    notes: [.method("One was left out."), .warning("Look out."),
                                            .result("B is lower.")])
        #expect(result.answer == "He is 0.5 (P < 0.001).")
        #expect(result.warnings == ["Look out."] && result.exhibits.count == 2 && result.tables.count == 1)
        #expect(result.methodsParagraphs == ["How it was done.", "One was left out."])
        let text = result.markdown()
        let places = try ["| population", "*Plot:*", "Look out.", "**Methods.**", "One was left out.", "**Results.**",
                          "B is lower."].map { try #require(text.range(of: $0), "\($0)").lowerBound }
        #expect(places == places.sorted())
    }

    /// Nothing is written for a figure that says it all.
    @Test func emptySectionsAreLeftOut() {
        let result = ResultDocument("Title", [.plot(ResultPlot(Self.table, form: .violins))])
        #expect(result.answer == nil && result.resultsParagraphs.isEmpty && result.methodsParagraphs.isEmpty)
        #expect(!result.markdown().contains("**"))
    }

    // MARK: - Files

    @Test func notesKeepTheirKinds() throws {
        let notes: [ResultNote] = [.method("a"), .result("b"), .warning("c")]
        let result = ResultDocument("T", [], notes: notes)
        #expect(try copy(result).notes == notes)
        // Another program reads plain strings.
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(result)) as? [String: Any]
        #expect(json?["notes"] as? [String] == ["a", "b", "c"])
    }

    @Test func notesFromOlderFilesStayInView() throws {
        let result = try read("\"blocks\": [], \"findings\": \"What\", \"notes\": [\"a\", \"b\"]")
        #expect(result.warnings == ["a", "b"] && result.results == "What")
    }

    @Test func olderPairwisePlotsBecomeScatters() throws {
        func column(_ name: String, _ values: String) -> String {
            "\"\(name)\": {\"name\": \"\(name)\", \"kind\": \"number\", \"values\": \(values)}"
        }
        let series = ["forward", "reverse"].map {
            "{\"name\": \"\($0)\", \"from\": [\"A\", \"A\"], \"to\": [\"B\", \"C\"], \(column("x", "[1, 2]")), "
                + "\(column("y", "[3, 4]")), \"intercept\": 2, \"slope\": 1}"
        }.joined(separator: ", ")
        let result = try read("""
            "blocks": [{"type": "pairwise", "x_label": "km", "y_label": "dcGD", "caption": "Pairs",
                        "series": [\(series)]}]
            """)
        guard case .plot(let plot) = try #require(result.blocks.first) else { Issue.record("no plot"); return }
        #expect(plot.form == .scatter && plot.table.rowCount == 4 && plot.table.caption == "Pairs")
        #expect(plot.table.columns.map(\.role) == [.from, .to, .x, .y, .series])
        #expect(plot.lines == ["forward", "reverse"].map { PlotLine(series: $0, intercept: 2, slope: 1) })
        #expect(try copy(result).blocks.count == 1)
    }

    @Test func plotsOfAnUnknownFormShowTheirValues() throws {
        let data = try JSONEncoder().encode(ResultDocument("T", [.plot(ResultPlot(Self.table, form: .violins))]))
        let text = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "violins", with: "ridges")
        #expect(try JSONDecoder().decode(ResultDocument.self, from: Data(text.utf8)).tables == [Self.table])
    }

    // MARK: - Shapes and grids

    @Test(arguments: [PlotForm.violins, .density])
    func shapesAreSaved(_ form: PlotForm) throws {
        let plot = ResultPlot(Self.table, form: form)
        #expect(plot.shapes.count == (form == .violins ? 2 : 1))
        guard case .plot(let saved) = try copy(ResultDocument("T", [.plot(plot)])).blocks[0] else {
            Issue.record("no plot"); return
        }
        #expect(saved == plot)
    }

    /// The curve of a density holds all the probability there is.
    @Test func aDensityAddsUpToOne() throws {
        let shape = try #require(PlotShape.density(of: (0..<200).map { sin(Double($0)) }))
        let area = zip(shape.places, shape.places.dropFirst()).enumerated().reduce(0.0) { total, next in
            let height = (shape.densities[next.offset] + shape.densities[next.offset + 1]) / 2
            return total + (next.element.1 - next.element.0) * height
        }
        #expect(abs(area - 1) < 0.01)
        #expect(PlotShape.density(of: [.nan]) == nil)
    }

    @Test func gridsAreSaved() throws {
        let named = try #require(ResultGrid(rows: ["a", "b"], columns: ["x", "y", "z"], values: [1, nil, 3, 4, 5, 6.5],
                                            units: "km", caption: "Distances"))
        let bounds = try #require(GeographicBounds(west: -114, east: -110, south: 24, north: 28))
        let raster = try #require(Raster(name: "r", rows: 2, cols: 2, bounds: bounds, values: [1, 2, .nan, 4]))
        let layer = ResultGrid(raster, units: "m")
        let saved = try copy(ResultDocument("T", [.grid(named), .grid(layer)]))
        guard case .grid(named) = saved.blocks[0], case .grid(layer) = saved.blocks[1] else {
            Issue.record("a grid changed"); return
        }
        #expect(named.summary == "2 by 3 values, from 1.00 to 6.50 km.")
        #expect(ResultGrid(rows: ["a"], columns: ["x"], values: [1, 2]) == nil)
    }

    @Test func linesThatCannotBeDrawnAreLeftOut() {
        let plot = ResultPlot(Self.table, form: .scatter, lines: [PlotLine(series: nil, intercept: .nan, slope: 1),
                                                                 PlotLine(series: nil, intercept: 1, slope: 2)])
        #expect(plot.lines.map { $0.value(at: 3) } == [7])
    }
}
