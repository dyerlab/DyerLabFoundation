//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotColumnsCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension PlotColumnsCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.plot + #"|\bhistogram\b"#, strength: .vague),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        let columns = words.names(.columns)
        var options: [String: JSONValue] = [:]
        options["y"] = columns.first.map(JSONValue.string)
        if columns.count > 1 { options["x"] = .string(columns[1]) }
        options["form"] = words.choice([
            "histogram": #"\bhistogram\b"#, "density": #"\bdensity\b"#, "bars": #"\bbars?\b"#,
        ]) ?? .string(columns.count > 1 ? "scatter" : "histogram")
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Scatter He against latitude",
                       ["form": .string("scatter"), "x": .string("latitude"), "y": .string("He")]),
        RequestExample("Histogram of He", ["form": .string("histogram"), "y": .string("He")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Is latitude correlated with He?",
    ]
}
