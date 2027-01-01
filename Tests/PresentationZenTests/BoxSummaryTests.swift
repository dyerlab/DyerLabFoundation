//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BoxSummaryTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("BoxSummary")
struct BoxSummaryTests {

    @Test("computes median and sd per category")
    func basicStats() {
        let t = DataTable(numbers: ["v": [10, 20, 30]],
                          strings: ["c": ["A", "A", "A"]],
                          roles: [.x: "c", .y: "v"])
        let boxes = t.boxSummary()
        #expect(boxes.count == 1)
        #expect(boxes[0].category == "A")
        #expect(boxes[0].median == 20.0)
        #expect(abs(boxes[0].sd - 10.0) < 0.0001)
    }

    @Test("empty table yields no summaries")
    func emptyInput() {
        let t = DataTable(numbers: ["v": []], strings: ["c": []], roles: [.x: "c", .y: "v"])
        #expect(t.boxSummary().isEmpty)
    }

    @Test("single-value category has nan sd")
    func singlePoint() {
        let t = DataTable(numbers: ["v": [42]],
                          strings: ["c": ["X"]],
                          roles: [.x: "c", .y: "v"])
        let boxes = t.boxSummary()
        #expect(boxes.count == 1)
        #expect(boxes[0].median == 42.0)
        #expect(boxes[0].sd.isNaN)
    }
}
