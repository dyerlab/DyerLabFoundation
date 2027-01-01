//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DateMdyTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI
import Testing
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("Date.mdy")
struct DateMdyTests {

    @Test("parses valid MM/dd/yyyy string")
    func validParse() throws {
        let d = try #require(Date.mdy("07/04/2024"))
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: d)
        #expect(comps.year == 2024)
        #expect(comps.month == 7)
        #expect(comps.day == 4)
    }

    @Test("returns nil for invalid input")
    func invalidInput() {
        #expect(Date.mdy("not-a-date") == nil)
    }

    @Test("returns nil for wrong format")
    func wrongFormat() {
        #expect(Date.mdy("2024-07-04") == nil)   // ISO format, not MM/dd/yyyy
    }
}
