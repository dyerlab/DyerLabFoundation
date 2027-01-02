//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphCentralityCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphCentralityCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bcentral|\bbetweenness\b|\bcloseness\b|\bdegrees?\b|\bhubs?\b|most connected"#,
                   strength: .faint),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        options["measures"] = words.choices([
            "degree": #"\bdegree"#, "closeness": #"\bcloseness"#, "betweenness": #"\bbetweenness"#,
        ])
        options["output"] = words.output
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Which populations are the hubs?"),
        RequestExample("Plot the betweenness of the nodes",
                       ["measures": .list(["betweenness"]), "output": .string("plot")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "List the edges",
    ]
}
