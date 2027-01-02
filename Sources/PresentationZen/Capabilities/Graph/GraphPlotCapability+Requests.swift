//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphPlotCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphPlotCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bkk\b|\bkamada|\bgraph space\b|\blay(?:ing)? (?:\w+ ){0,3}out\b|"#
                   + #"\blaid out\b|\blayouts?\b|\btopolog|"#
                   + #"\b(?:not|without|off|instead of|rather than) (?:on |onto )?(?:a |the )?map\b"#, strength: .only),
        // "Draw it with nodes sized by He" is a drawing, though He names an analysis of genotypes.
        RequestCue(RequestTerms.sizing, strength: .faint, unless: RequestTerms.map,
                   yieldsTo: ["graph_centrality", "graph_edges"]),
        RequestCue(#"\bdraw\b|\bshow\b|\bdisplay\b|"# + RequestTerms.plot, strength: .last),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        GraphMapCapability.options(from: words)
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Plot the graph"),
        RequestExample("Lay the graph out with Kamada-Kawai"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Draw it on a map",
    ]
}
