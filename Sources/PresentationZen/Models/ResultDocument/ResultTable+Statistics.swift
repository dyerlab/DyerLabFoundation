//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultTable+Statistics.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension ResultTable {

    /// Creates a two-column table of named values.
    ///
    /// Their units differ, so whole numbers are written without decimals even beside fractions.
    ///
    /// - Parameters:
    ///   - statistics: The names and values.
    ///   - caption: What the table shows (default nothing).
    init(statistics: [(name: String, value: Double?)], caption: String = "") {
        self.init([FigureColumn(name: "statistic", values: .text(statistics.map(\.name))),
                   FigureColumn(name: "value", values: .numbers(statistics.map(\.value)))], caption: caption)
        hasMixedUnits = true
    }
}
