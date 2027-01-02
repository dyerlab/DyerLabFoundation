//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension EdgeContortionCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bcontort|\bbarriers?\b|\bcompressed\b|\bextended edges?\b|\bcorridors?\b|"#
                   + #"\b(?:longer|shorter) than expected\b"#),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        words.contains(#"\btypical\b"#) ? ["reference": .string("typical_edge")] : [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Where are the barriers to gene flow?"),
        RequestExample("Edge contortion against a typical edge", ["reference": .string("typical_edge")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Which populations are sources of migrants?",
    ]
}
