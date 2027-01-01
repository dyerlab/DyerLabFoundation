//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DateBoundaryTests.swift
//  DyerlabCoreTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import DyerlabCore

@Suite("Date day and month helpers")
struct DateBoundaryTests {

    let noon = Calendar.current.date(from: DateComponents(year: 2024, month: 2, day: 10, hour: 12))!

    @Test("endOfDay is one second before the next midnight")
    func dayBounds() {
        let nextMidnight = Calendar.current.date(byAdding: .day, value: 1, to: noon.startOfDay)!
        #expect(noon.endOfDay == nextMidnight.addingTimeInterval(-1))
    }

    @Test("onThisDay includes both ends of the day and excludes the next")
    func onThisDay() {
        #expect(noon.startOfDay.onThisDay(day: noon))
        #expect(noon.endOfDay.onThisDay(day: noon))
        #expect(!noon.endOfDay.addingTimeInterval(1).onThisDay(day: noon))
    }

    @Test("daysInMonth handles leap years")
    func daysInMonth() {
        #expect(noon.daysInMonth() == 29)
        #expect(noon.daysInMonth(2, 2023) == 28)
        #expect(noon.daysInMonth(12) == 31)
    }

    @Test("month boundaries")
    func monthBounds() {
        let comps = Calendar.current.dateComponents([.month, .day],
                                                    from: Date.endOfMonth(currentDate: noon))
        #expect(Date.startOfMonth(currentDate: noon).get(.day) == 1)
        #expect(comps.month == 2 && comps.day == 29)
    }

    @Test("daysOfMonth lists every midnight of the month in order")
    func daysOfMonth() {
        let days = Date.daysOfMonth(containing: noon)
        #expect(days.count == 29)
        #expect(days.first == Date.startOfMonth(currentDate: noon))
        #expect(days.last == Date.endOfMonth(currentDate: noon))
        #expect(days == days.sorted() && days.allSatisfy { $0 == $0.startOfDay })
    }

    @Test("randomDates are sorted and within range")
    func randomDates() {
        let dates = Date.randomDates(count: 50, days: 10)
        #expect(dates.count == 50)
        #expect(dates == dates.sorted())
        #expect(dates.allSatisfy { $0 <= .now && $0 >= Date(timeIntervalSinceNow: -10 * 86_400 - 1) })
    }
}
