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

    private func groups(_ plot: ResultPlot) throws -> [ViolinGroup] {
        ViolinGroup.groups(in: try #require(DataTable(figureColumns: plot.table.columns)))
    }

    @Test func outlinesStayWithinTheData() throws {
        let groups = try groups(plot([100, 4, 1]))
        #expect(groups.map(\.name) == ["g0", "g1", "g2"] && groups[1].outline().isEmpty && groups[2].outline().isEmpty)
        let outline = groups[0].outline()
        #expect(outline.first?.y == 1 && outline.last?.y == 2 && outline.map(\.width).max() == 1)
        // The values crowd toward the lowest.
        #expect(outline[5].width > outline[58].width)
        #expect(ViolinGroup(id: 0, name: "", values: Array(repeating: 1, count: 50)).outline().isEmpty)
    }

    /// Too many values to save keep their shape and nearly their mean.
    @Test func longViolinsAreShortened() throws {
        let long = plot([5000, 3000, 30])
        let result = ResultDocument("Ae", [.plot(long)]).limited(toValues: 5000)
        guard case .plot(let short) = result.blocks[0] else { Issue.record("no plot"); return }
        #expect(short.form == .violins && result.notes.count == 1)
        for (before, after) in zip(try groups(long), try groups(short)) {
            #expect(after.values.count == min(200, before.values.count))
            #expect(after.values.first == before.values.first && after.values.last == before.values.last)
            #expect(abs(before.mean - after.mean) < 0.005)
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
