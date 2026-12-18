//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ScatterPlotFitTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZenCore

@MainActor
struct ScatterPlotFitTests {

    @Test("fits match R's coef(lm(y ~ x)) and span each series' x range")
    func fitsPerSeries() throws {
        // R: coef(lm(c(1, 3, 2, 5) ~ c(0, 1, 2, 3))) = intercept 1.1, slope 1.1
        let table = DataTable(numbers: ["x": [0, 1, 2, 3, 0.5, 1.5],
                                        "y": [1, 3, 2, 5, 9, 9]],
                              strings: ["g": ["A", "A", "A", "A", "B", "B"]],
                              roles: [.x: "x", .y: "y", .series: "g"])
        let fits = ScatterPlot(table, xLabel: "", yLabel: "", showsFitLines: true).fits
        #expect(fits.count == 1, "B has two points, fewer than the default minimum of 3")
        let fit = try #require(fits.first)
        #expect(fit.series == "A")
        #expect(abs(fit.intercept - 1.1) < 1e-12)
        #expect(abs(fit.slope - 1.1) < 1e-12)
        #expect(fit.minimumX == 0 && fit.maximumX == 3)

        let twoPoint = ScatterPlot(table, xLabel: "", yLabel: "", showsFitLines: true, minimumFitPoints: 2).fits
        #expect(twoPoint.map(\.series) == ["A", "B"])
        #expect(twoPoint.last?.slope == 0)
    }

    @Test("no line when x has no spread")
    func noSpread() {
        #expect(ScatterFit(series: "", points: [(1, 1), (1, 2), (1, 3)], minimumPoints: 3) == nil)
    }

    @Test("series keep the order they first appear")
    func seriesOrder() {
        let table = DataTable(numbers: ["x": [1, 2, 3], "y": [1, 2, 3]],
                              strings: ["g": ["Male", "Female", "Male"]],
                              roles: [.x: "x", .y: "y", .series: "g"])
        #expect(ScatterPlot(table, xLabel: "", yLabel: "").seriesOrder == ["Male", "Female"])
    }
}
