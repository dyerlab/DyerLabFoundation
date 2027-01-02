//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TableRowsCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension TableRowsCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\brows?\b|\bshow\b|\blist\b"#, strength: .faint,
                   yieldsTo: ["summarize_columns"]),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "count": [#"(\d+)\s*rows?\b"#],
        "first": [#"\bfrom row\s*(\d+)"#],
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Show the first 10 rows", ["count": .integer(10)]),
        RequestExample("Show 5 rows from row 3", ["count": .integer(5), "first": .integer(3)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Summarize the table",
    ]
}
