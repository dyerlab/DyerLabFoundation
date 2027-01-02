//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSourceSinkCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphSourceSinkCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bsources?\b|\bsinks?\b|\bgene flow\b|\bmigra|\basymmetr"#,
                   yieldsTo: ["edge_contortion", "source_sink_gradient"]),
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
        words.contains(#"\bedges?\b|\basymmetr"#) ? ["table": .string("edges")] : [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Which populations are sources of migrants?"),
        RequestExample("Asymmetric gene flow along the edges", ["table": .string("edges")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Does gene flow run from south to north?",
        "Where are the barriers to gene flow?",
    ]
}
