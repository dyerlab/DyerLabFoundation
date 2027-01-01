//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BenjaminiHochbergTests.swift
//  MatrixTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
@testable import Matrix

struct BenjaminiHochbergTests {

    @Test func matchesAHandWorkedExample() {
        // Ranked 0.01, 0.02, 0.03, 0.5 of 4: 0.04, 0.04, 0.04, 0.5.
        let q = benjaminiHochberg([0.03, 0.5, 0.01, 0.02])
        for (value, expected) in zip(q, [0.04, 0.5, 0.04, 0.04]) { #expect(abs(value - expected) < 1e-12) }
    }

    @Test func isNeverAboveOneOrBelowP() {
        let p = [0.9, 0.95, 1, 0.2], q = benjaminiHochberg(p)
        #expect(zip(p, q).allSatisfy { $0 <= $1 && $1 <= 1 })
        #expect(benjaminiHochberg([]).isEmpty)
    }
}
