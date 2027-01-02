//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ViolinPlotTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZenCore
import Testing
@testable import DyerlabContract
@testable import PresentationZen

struct ViolinPlotTests {

    private func plot(_ counts: [Int]) -> ResultPlot {
        let rows = counts.enumerated().flatMap { group, count in
            (0..<count).map { (name: "g\(group)", value: 1 + pow(Double($0) / Double(max(count - 1, 1)), 2)) }
        }
        return ResultPlot(ResultTable([
            FigureColumn(name: "group", role: .x, values: .text(rows.map(\.name))),
            FigureColumn(name: "Ae", role: .y, values: .numbers(rows.map(\.value))),
        ]), form: .violins)
    }

    @Test func shapesStayWithinTheData() {
        let shapes = plot([100, 4, 1]).shapes
        #expect(shapes.map(\.name) == ["g0", "g1", "g2"] && shapes[1].places.isEmpty && shapes[2].places.isEmpty)
        #expect(shapes[0].places.first == 1 && shapes[0].places.last == 2)
        // The values crowd toward the lowest.
        #expect(shapes[0].densities[5] > shapes[0].densities[58])
        let alike = ResultTable([
            FigureColumn(name: "group", role: .x, values: .text(Array(repeating: "a", count: 50))),
            FigureColumn(name: "Ae", role: .y, values: .numbers(Array(repeating: 1, count: 50))),
        ])
        #expect(PlotShape.violins(of: alike).map(\.places) == [[]])
    }

    /// Too many values to save leave fewer, with the shapes of all of them.
    @Test func longViolinsAreShortened() {
        let long = plot([5000, 3000, 30])
        let result = ResultDocument("Ae", [.plot(long)]).limited(toValues: 5000)
        guard case .plot(let short) = result.blocks[0] else { Issue.record("no plot"); return }
        #expect(short.form == .violins && result.notes.count == 1)
        #expect(short.shapes == long.shapes && short.shapes.map(\.count) == [5000, 3000, 30])
        for (before, after) in zip(PlotShape.groups(of: long.table), PlotShape.groups(of: short.table)) {
            #expect(after.values.count == min(200, before.values.count))
            #expect(after.values.first == before.values.first && after.values.last == before.values.last)
        }
    }

    @Test func rCodeMatches() throws {
        func code(_ counts: [Int]) throws -> String {
            let table = try #require(DataTable(figureColumns: plot(counts).table.columns))
            return try #require(RFigureChunk(title: "t", legend: "", table: table, form: .violins, xLabel: "",
                                             yLabel: "")).code
        }
        #expect(try code([30, 30]).contains("geom_violin( scale = \"width\" )"))
        #expect(try code([10, 3]).contains("filter( d, n() >= 5, .by = group )"))
        #expect(try code([10, 3]).contains("geom_jitter"))
        #expect(try code(Array(repeating: 6, count: 41)).contains("geom_boxplot"))
    }
}
