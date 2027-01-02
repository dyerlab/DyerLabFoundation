//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeSupportCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension EdgeSupportCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bbootstrap|\bsupport(?:ed)?\b"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "bootstraps": [#"(\d[\d,]*)\s*(?:bootstrap\w*|replicates?|resamples?|times)\b"#],
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("How well supported are the edges?"),
        RequestExample("Bootstrap the population graph with 20 replicates", ["bootstraps": .integer(20)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Estimate a population graph",
    ]
}
