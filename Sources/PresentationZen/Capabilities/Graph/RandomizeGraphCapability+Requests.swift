//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RandomizeGraphCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension RandomizeGraphCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\brandom graph|\brandomi[sz]e|\brewire"#),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        words.choice(["edge_count": #"\bnumber of edges\b|\bedge count\b"#, "degrees": #"\bdegrees?\b"#])
            .map { ["keep": $0] } ?? [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Make a random graph with the same degrees", ["keep": .string("degrees")]),
        RequestExample("Random graph with the same number of edges", ["keep": .string("edge_count")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot the graph",
    ]
}
