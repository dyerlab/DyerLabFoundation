//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SourceSinkGradientCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension SourceSinkGradientCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bsources?\b|\bsinks?\b|\bgene flow\b|\bmigra"#,
                   RequestTerms.latitude + "|" + RequestTerms.longitude + #"|\bgradient\b"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "gamma": [#"\bgamma\s*(?:of|=)?\s*(\d*\.?\d+)"#],
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        words.choice(["latitude": RequestTerms.latitude, "longitude": RequestTerms.longitude])
            .map { ["axis": $0] } ?? [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Does gene flow run from south to north?", ["axis": .string("latitude")]),
        RequestExample("Do sources of migrants change with longitude?", ["axis": .string("longitude")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Which populations are sources of migrants?",
    ]
}
