//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataTableTransformTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("DataTable transforms")
struct DataTableTransformTests {

    @Test("histogram counts sum to sample size with x/y roles pre-set")
    func histogram() {
        let t = DataTable(numbers: ["v": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]], roles: [.y: "v"])
        let h = t.histogram(of: "v", bins: 5)
        #expect(h.column(for: .x) == "bin")
        #expect(h.column(for: .y) == "count")
        #expect(h.rowCount == 5)
        #expect(h.column("count").reduce(0, +) == 10)
    }

    @Test("histogram of identical values collapses to one bin")
    func histogramIdentical() {
        let t = DataTable(numbers: ["v": [5, 5, 5]], roles: [.y: "v"])
        #expect(t.histogram(bins: 10).rowCount == 1)
    }

    @Test("frequency buckets a column and drops out-of-range values")
    func frequency() {
        let t = DataTable(numbers: ["v": [1, 2, 2, 3, 3, 3, 9]], roles: [.y: "v"])
        let f = t.frequency(range: 1...5)
        #expect(f.rowCount == 5)
        #expect(f.column("count") == [1, 2, 3, 0, 0])
        #expect(f.xKind == .category)
    }

    @Test("collapsed(by:.year) sums per year and drops undated rows implicitly")
    func collapsedByYear() {
        var c = DateComponents()
        c.day = 1
        c.year = 2024; c.month = 7
        let jul24 = Calendar.current.date(from: c)!
        c.month = 10
        let oct24 = Calendar.current.date(from: c)!
        c.year = 2025; c.month = 3
        let mar25 = Calendar.current.date(from: c)!

        let t = DataTable(numbers: ["v": [10, 5, 7]],
                          dates: ["d": [jul24, oct24, mar25]],
                          roles: [.x: "d", .y: "v"])
        let g = t.collapsed(by: .year)
        #expect(g.rowCount == 2)
        #expect(g.column("period") == [2024, 2025])
        #expect(g.column("total") == [15, 7])
    }

    @Test("trendline spans the x range and satisfies y = slope*x + intercept")
    func trendline() {
        let t = DataTable(numbers: ["x": [1, 2, 3, 4], "y": [0, 0, 0, 0]],
                          roles: [.x: "x", .y: "y"])
        let rows = t.trendline(intercept: 3, slope: 2.5).plotRows
        #expect(rows.count == 2)
        #expect(rows[0].x == .number(1))
        #expect(rows[1].x == .number(4))
        #expect(abs(rows[0].y - (2.5 * 1 + 3)) < 0.0001)
        #expect(abs(rows[1].y - (2.5 * 4 + 3)) < 0.0001)
    }

    @Test("boxSummary computes per-category median")
    func boxSummary() {
        let t = DataTable(numbers: ["y": [10, 20, 30, 100, 200, 300]],
                          strings: ["c": ["A", "A", "A", "B", "B", "B"]],
                          roles: [.x: "c", .y: "y"])
        let boxes = t.boxSummary()
        #expect(boxes.count == 2)
        #expect(boxes.first(where: { $0.category == "A" })?.median == 20)
        #expect(boxes.first(where: { $0.category == "B" })?.median == 200)
    }

    @Test("summary defaults to the y-bound column and reports 7 rows")
    func summaryDefaultsToYRole() {
        let t = DataTable(numbers: ["value": [1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 6, 6, 7]],
                          roles: [.y: "value"])
        let s = t.summary(of: nil)
        #expect(s.rowCount == 7)
        #expect(s.columnNames == ["statistic", "value"])
        #expect(s.kind(of: "statistic") == .category)
        #expect(s.kind(of: "value") == .number)
    }

    @Test("summary reports count, quartiles, mean, and extrema in order")
    func summary() {
        let t = DataTable(numbers: ["v": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]], roles: [.y: "v"])
        let s = t.summary(of: "v")
        #expect(s.rowCount == 7)
        #expect(s.column(for: .x) == "statistic")
        #expect(s.column(for: .y) == "value")
        #expect(s.stringColumn("statistic").compactMap { $0 } ==
                ["Count", "Minimum", "1st Quartile", "Median", "Mean", "3rd Quartile", "Maximum"])
        let values = s.column("value")
        #expect(values[0] == 10)
        #expect(values[1] == 1)
        #expect(abs(values[2] - 3.25) < 0.0001)
        #expect(abs(values[3] - 5.5) < 0.0001)
        #expect(abs(values[4] - 5.5) < 0.0001)
        #expect(abs(values[5] - 7.75) < 0.0001)
        #expect(values[6] == 10)
    }
}
