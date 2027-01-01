//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataTableTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.06.23.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("DataTable roles & resolution")
struct DataTableTests {

    private func sample() -> DataTable {
        DataTable(numbers: ["x": [1, 2, 3], "y": [10, 20, 30]],
                  strings: ["g": ["A", "A", "B"], "lab": ["p", "q", "r"]])
    }

    @Test("fluent role assignment is immutable and records column names")
    func rolesFluent() {
        let t = sample().x("x").y("y").series("g").label("lab")
        #expect(t.column(for: .x) == "x")
        #expect(t.column(for: .y) == "y")
        #expect(t.column(for: .series) == "g")
        #expect(t.column(for: .label) == "lab")
        // Original table is untouched (value semantics).
        #expect(sample().column(for: .x) == nil)
    }

    @Test("plotRows resolves a numeric x with series and skips when roles missing")
    func plotRowsNumeric() {
        let t = sample().x("x").y("y").series("g")
        let rows = t.plotRows
        #expect(rows.count == 3)
        #expect(rows[0].x == .number(1))
        #expect(rows[0].y == 10)
        #expect(rows[0].series == "A")
        #expect(t.xKind == .number)
        #expect(t.seriesValues == ["A", "B"])
        #expect(sample().plotRows.isEmpty)   // no x/y roles bound
    }

    @Test("plotRows resolves a categorical x")
    func plotRowsCategorical() {
        let t = DataTable(numbers: ["y": [5, 6]], strings: ["c": ["L", "M"]]).x("c").y("y")
        #expect(t.xKind == .category)
        #expect(t.plotRows.first?.x == .category("L"))
    }

    @Test("plotRows resolves a temporal x")
    func plotRowsDate() {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        let t = DataTable(numbers: ["y": [1, 2]],
                          dates: ["d": [base, base.addingTimeInterval(86_400)]]).x("d").y("y")
        #expect(t.xKind == .date)
        #expect(t.plotRows.first?.x == .date(base))
    }

    @Test("plotRows skips rows whose y is non-finite")
    func skipsNonFiniteY() {
        let t = DataTable(numbers: ["x": [1, 2], "y": [Double.nan, 5]]).x("x").y("y")
        #expect(t.plotRows.count == 1)
        #expect(t.plotRows.first?.y == 5)
    }
}
