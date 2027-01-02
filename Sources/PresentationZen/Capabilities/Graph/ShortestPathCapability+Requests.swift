//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ShortestPathCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension ShortestPathCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bpaths?\b|\broute\b"#),
        RequestCue(strength: .general, needsNameRange: true),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        let nodes = words.names(.nodes)
        return nodes.count == 2 ? ["from": .string(nodes[0]), "to": .string(nodes[1])] : [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("What is the path from BaC to SenBas?", ["from": .string("BaC"), "to": .string("SenBas")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Compute cGD between all nodes",
    ]
}
