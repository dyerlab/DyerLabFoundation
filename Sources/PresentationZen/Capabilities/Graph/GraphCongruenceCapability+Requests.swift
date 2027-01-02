//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphCongruenceCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphCongruenceCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bcongruen"#),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Are the plant and pollinator graphs congruent?"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Summarize the graph",
    ]
}
