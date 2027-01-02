//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension PopulationGraphCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bpop(?:ulation)?[- ]?graphs?\b|\bnetwork\b"#,
                   yieldsTo: ["edge_support", "population_graph_diagnostics"]),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Estimate a population graph"),
        RequestExample("Make a popgraph"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Is this sample good enough for a popgraph?",
        "How well supported are the edges?",
    ]
}
