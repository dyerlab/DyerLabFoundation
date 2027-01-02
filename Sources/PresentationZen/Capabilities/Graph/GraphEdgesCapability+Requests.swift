//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphEdgesCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphEdgesCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bedges?\b|\bweights?\b|\bconnections?\b|\blinks?\b"#, strength: .faint),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("List the edges"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "How many edges are there?",
    ]
}
