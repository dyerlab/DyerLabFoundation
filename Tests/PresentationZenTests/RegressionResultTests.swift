//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RegressionResultTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("RegressionResult")
struct RegressionResultTests {

    @Test("default initializer produces empty, nan-filled result")
    func defaultInit() {
        let r = RegressionResult()
        #expect(r.isEmpty)
        #expect(r.slope.isNaN)
        #expect(r.intercept.isNaN)
        #expect(r.r2.isNaN)
    }

    @Test("isEmpty is false when fitted points are provided")
    func nonEmpty() {
        let fitted = [PlotRow(id: 0, x: .number(0), y: 0),
                      PlotRow(id: 1, x: .number(1), y: 1)]
        let r = RegressionResult(slope: 1.0, intercept: 0.0, r2: 1.0, fitted: fitted)
        #expect(!r.isEmpty)
    }

    @Test("summary exposes the coefficients as a coefficient/value DataTable")
    func summaryTable() {
        let r = RegressionResult(slope: 2.0, intercept: -1.5, r2: 0.9, fitted: [])
        let table = r.summary
        #expect(table.rowCount == 3)
        #expect(table.stringColumn("coefficient") == ["slope", "intercept", "rSquared"])
        #expect(table.numericColumn("value").compactMap { $0 } == [2.0, -1.5, 0.9])
        #expect(table.column(for: .x) == "coefficient")
        #expect(table.column(for: .y) == "value")
    }
}
