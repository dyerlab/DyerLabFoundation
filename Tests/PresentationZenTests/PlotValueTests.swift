//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotValueTests.swift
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

@Suite("PlotValue")
struct PlotValueTests {

    @Test("accessors return the wrapped value only for the matching kind")
    func accessors() {
        #expect(PlotValue.number(3).doubleValue == 3)
        #expect(PlotValue.number(3).dateValue == nil)
        #expect(PlotValue.category("A").stringValue == "A")
        #expect(PlotValue.category("A").doubleValue == nil)
        let now = Date.now
        #expect(PlotValue.date(now).dateValue == now)
    }
}
