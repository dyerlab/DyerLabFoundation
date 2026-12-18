//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StripPlotTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZenCore

@MainActor
struct StripPlotTests {

    private let table = DataTable(numbers: ["v": [1, 2, 9, 4, 6]],
                                  strings: ["g": ["Male", "Male", "Male", "Female", "Female"]],
                                  roles: [.x: "g", .y: "v"])

    @Test("groups keep the order they first appear")
    func groupOrder() {
        #expect(StripPlot(table).groupOrder == ["Male", "Female"])
    }

    @Test("means and medians per group, in group order")
    func centers() {
        let means = StripPlot(table).centers
        #expect(means.map(\.group) == ["Male", "Female"])
        #expect(means.map(\.value) == [4, 5])
        #expect(StripPlot(table, summary: .median).centers.map(\.value) == [2, 5])
        #expect(StripPlot(table, summary: .none).centers.isEmpty)
    }

    @Test("medians of even counts average the middle two")
    func evenMedian() {
        #expect(StripSummary.median.value(of: [4, 1, 3, 2]) == 2.5)
        #expect(StripSummary.mean.value(of: []) == nil)
    }

    @Test("axis ticks include both ends of a fixed range")
    func axisTicks() {
        #expect((0.0...1.0).axisTicks() == [0, 0.25, 0.5, 0.75, 1])
        #expect((2.0...2.0).axisTicks() == [2])
        #expect((0.0...10.0).axisTicks(intervals: 0) == [0, 10])
    }

    @Test("points spread evenly within their own group's column")
    func placements() {
        let xs = StripPlot(table, spread: 0.5).placements.map(\.x)
        // Male rows 0–2 sit around 0; Female rows 3–4 around 1; a single point would sit on the center.
        #expect(xs == [-0.25, 0, 0.25, 0.75, 1.25])
        let single = DataTable(numbers: ["v": [3]], strings: ["g": ["A"]], roles: [.x: "g", .y: "v"])
        #expect(StripPlot(single).placements.map(\.x) == [0])
    }
}
