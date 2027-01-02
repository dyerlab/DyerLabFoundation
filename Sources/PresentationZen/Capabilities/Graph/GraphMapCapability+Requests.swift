//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphMapCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphMapCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.map, isAlongside: true, yieldsTo: ["graph_plot"]),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var sizes = DiversityWords.sizes(in: words, .nodeNumbers, individuals: "N")
        if words.names(.nodeNumbers).isEmpty, words.contains(#"\bvariance\b"#) { sizes.append("node_size") }
        return JSONValue.oneOrSeveral(sizes).map { ["size": $0] } ?? [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Draw it on a map"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot the graph",
    ]
}
