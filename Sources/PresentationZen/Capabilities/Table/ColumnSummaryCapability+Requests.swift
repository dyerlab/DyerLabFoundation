//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ColumnSummaryCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension ColumnSummaryCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bsummar|\bmeans?\b|standard deviations?|\bdescribe\b"#, strength: .faint),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Give me the mean and standard deviation of each column"),
        RequestExample("Summarize the table"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Show the first 10 rows",
    ]
}
