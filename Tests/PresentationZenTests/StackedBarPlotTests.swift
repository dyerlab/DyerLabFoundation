//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StackedBarPlotTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZenCore

@MainActor
struct StackedBarPlotTests {

    private let table = DataTable(numbers: ["n": [3, 0, 2, 1, 4, 0]],
                                  strings: ["bar": ["Male", "Male", "Male", "Female", "Female", "Female"],
                                            "kind": ["None", "Miner", "Chewing", "None", "Miner", "Chewing"]],
                                  roles: [.x: "bar", .y: "n", .series: "kind"])

    @Test("bars keep the order they first appear, not alphabetical order")
    func barOrder() {
        #expect(StackedBarPlot(table).barOrder == ["Male", "Female"])
    }

    @Test("series keep the order they first appear")
    func seriesOrder() {
        #expect(StackedBarPlot(table).seriesOrder == ["None", "Miner", "Chewing"])
    }

    @Test("the legend lists only series with a positive amount somewhere")
    func legendSeries() {
        let sparse = DataTable(numbers: ["n": [3, 0, 2, 0]],
                               strings: ["bar": ["A", "A", "B", "B"], "kind": ["X", "Y", "X", "Y"]],
                               roles: [.x: "bar", .y: "n", .series: "kind"])
        #expect(StackedBarPlot(sparse).legendSeries == ["X"])
        #expect(StackedBarPlot(table).legendSeries == ["None", "Miner", "Chewing"])
    }

    @Test("defaults: normalized, compact, no legend")
    func defaults() {
        let plot = StackedBarPlot(table)
        #expect(plot.isNormalized)
        #expect(plot.style == .compact)
        #expect(!plot.showsLegend)
        #expect(plot.barHeight == 16)
    }
}
