//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DateRegressionTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("DateRegression")
struct DateRegressionTests {

    private func table(_ pairs: [(Date, Double)]) -> DataTable {
        DataTable(numbers: ["v": pairs.map(\.1)],
                  dates: ["d": pairs.map(\.0)],
                  roles: [.x: "d", .y: "v"])
    }

    @Test("returns nil for fewer than 2 dated points")
    func tooFewPoints() {
        #expect(DateRegression(table([(.now, 1.0)])) == nil)
    }

    @Test("returns nil when the x role is not a date column")
    func noDateRole() {
        let t = DataTable(numbers: ["x": [1, 2], "y": [1, 2]], roles: [.x: "x", .y: "y"])
        #expect(DateRegression(t) == nil)
    }

    @Test("fits positive slope to a linearly ascending series")
    func positiveTrend() throws {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        let t = table((0..<5).map { (base.addingTimeInterval(Double($0) * 86_400), Double($0) * 2.0) })
        let result = try #require(DateRegression(t))
        #expect(result.slope > 0)
        #expect(result.r2 > 0.99)
        #expect(result.fitted.count == 5)
    }

    @Test("slope is negative for a descending series")
    func negativeTrend() throws {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        let t = table((0..<5).map { (base.addingTimeInterval(Double($0) * 86_400), Double(4 - $0) * 3.0) })
        let result = try #require(DateRegression(t))
        #expect(result.slope < 0)
    }

    @Test("averages multiple points sharing the same date")
    func duplicateDates() throws {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        let t = table([(base, 10.0), (base, 20.0), (base.addingTimeInterval(86_400), 30.0)])
        let result = try #require(DateRegression(t))
        #expect(result.fitted.count == 2)   // two unique dates
        #expect(abs(result.fitted[0].y - 15.0) < 0.0001)
    }

    @Test("flat y-series produces zero slope and NaN r2")
    func flatSeries() throws {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        let t = table((0..<4).map { (base.addingTimeInterval(Double($0) * 86_400), 5.0) })
        let result = try #require(DateRegression(t))
        #expect(abs(result.slope) < 0.0001)
        #expect(result.r2.isNaN)
    }
}
