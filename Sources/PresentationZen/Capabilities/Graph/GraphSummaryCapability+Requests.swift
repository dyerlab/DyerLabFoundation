//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSummaryCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphSummaryCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.summary + #"|\bcomponents?\b|\bdiameter\b|\bdensity\b"#, strength: .vague,
                   unless: RequestTerms.onlyAxis, yieldsTo: ["graph_map"]),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Summarize the graph"),
        RequestExample("How many edges are there?"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "List the edges",
    ]
}
