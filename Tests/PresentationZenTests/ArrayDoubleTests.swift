//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ArrayDoubleTests.swift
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

@Suite("Array<Double> extensions")
struct ArrayDoubleTests {

    @Test("sum")
    func sum() { #expect([1.0, 2.0, 3.0, 4.0].sum() == 10.0) }

    @Test("mean")
    func mean() { #expect([2.0, 4.0, 6.0].mean() == 4.0) }

    @Test("median even count")
    func medianEven() { #expect([1.0, 2.0, 3.0, 4.0].median() == 2.5) }

    @Test("median odd count")
    func medianOdd() { #expect([1.0, 2.0, 3.0].median() == 2.0) }

    @Test("sample standard deviation")
    func standardDeviation() {
        #expect(abs([0.0, 2.0, 4.0].sd() - 2.0) < 0.0001)
    }

    @Test("quantile interpolates between order statistics")
    func quantile() {
        let v = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0]
        #expect(abs(v.quantile(0.25) - 3.25) < 0.0001)
        #expect(abs(v.quantile(0.5) - 5.5) < 0.0001)
        #expect(abs(v.quantile(0.75) - 7.75) < 0.0001)
        #expect(v.quantile(0) == 1)
        #expect(v.quantile(1) == 10)
    }

    @Test("discretize counts occurrences per value")
    func discretize() {
        let d = [1.0, 2.0, 1.0, 3.0, 2.0, 1.0].discretize
        #expect(d[1.0] == 3)
        #expect(d[2.0] == 2)
        #expect(d[3.0] == 1)
    }
}
