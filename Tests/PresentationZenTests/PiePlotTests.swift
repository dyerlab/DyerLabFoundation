//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PiePlotTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI
import Testing
@testable import PresentationZenCore

@MainActor
struct PiePlotTests {

    private let table = DataTable(numbers: ["n": [4, 3, 2]],
                                  strings: ["name": ["None", "Miner", "Chewing"]],
                                  roles: [.x: "name", .y: "n", .label: "name"])
    private let colors: [String: Color] = ["None": .green, "Miner": .orange, "Chewing": .brown, "Unknown": .gray]

    @Test("the default color domain is alphabetical, as before")
    func alphabeticalDomain() {
        #expect(PiePlot(table, colors: colors).colorDomain(for: colors) == ["Chewing", "Miner", "None", "Unknown"])
    }

    @Test("table order keeps the slices' order, then colors with no slice, alphabetically")
    func tableDomain() {
        let plot = PiePlot(table, colors: colors, sliceOrder: .table)
        #expect(plot.colorDomain(for: colors) == ["None", "Miner", "Chewing", "Unknown"])
    }

    @Test("a slice name repeated in the table appears once")
    func repeatedSlices() {
        let repeated = DataTable(numbers: ["n": [1, 1, 1]],
                                 strings: ["name": ["B", "A", "B"]],
                                 roles: [.x: "name", .y: "n", .label: "name"])
        let plot = PiePlot(repeated, colors: ["A": .red, "B": .blue], sliceOrder: .table)
        #expect(plot.colorDomain(for: ["A": .red, "B": .blue]) == ["B", "A"])
    }

    @Test("new options default to the old look")
    func defaults() {
        let plot = PiePlot(table)
        #expect(plot.style == .figure)
        #expect(plot.sliceOrder == .alphabetical)
        #expect(plot.sliceTextColor == nil)
        #expect(plot.angularInset == 1.5)
    }
}
