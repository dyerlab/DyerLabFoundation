//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CorrelationCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension CorrelationCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bcorrelat"#, strength: .general),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        if !words.names(.columns).isEmpty { options["columns"] = .list(words.names(.columns)) }
        if words.contains(#"\bspearman\b|\branks?\b"#) { options["method"] = .string("spearman") }
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Is latitude correlated with He?", ["columns": .list(["latitude", "He"])]),
        RequestExample("Spearman correlation of latitude and He",
                       ["columns": .list(["latitude", "He"]), "method": .string("spearman")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Regress He on latitude",
    ]
}
