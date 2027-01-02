//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphDiagnosticsCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension PopulationGraphDiagnosticsCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bdiagnos|\b(?:good|large|big) enough\b"#),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Is this sample good enough for a popgraph?"),
        RequestExample("Popgraph diagnostics"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Estimate a population graph",
    ]
}
