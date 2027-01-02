//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ReportTextTests.swift
//  MatrixTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Testing
@testable import Matrix

/// Numbers in saved sentences are written one way in every region.
struct ReportTextTests {

    @Test func countsAlwaysHaveCommas() {
        #expect(2605.reportText == "2,605")
        #expect((-1_234_567).reportText == "-1,234,567")
        #expect(AnalysisReport.count(1377) == "1,377")
    }

    @Test func valuesAlwaysHaveADecimalPoint() {
        #expect(1250.5.reportText == "1,250.5")
        #expect(0.05.reportText == "0.05")
    }
}
