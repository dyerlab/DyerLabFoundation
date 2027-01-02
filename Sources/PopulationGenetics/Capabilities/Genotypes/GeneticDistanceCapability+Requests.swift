//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticDistanceCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GeneticDistanceCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(GeneticTerms.distanceMeasure, #"\bpairwise\b|\bmatri(?:x|ces)\b|\bdistances?\b"#,
                   yieldsTo: ["genetic_isolation"]),
        RequestCue(#"\bdistances? matri|\bdistances? (?:between|among)\b|geographic distances?"#,
                   yieldsTo: ["genetic_isolation"]),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        if words.contains(#"\bindividuals?\b"#) { options["among"] = .string("individuals") }
        options["measure"] = words.choice(GeneticTerms.measures) ?? words.choice([
            "amova": #"\bamova\b|\bsmouse\b"#, "bray": #"\bbray"#,
            "great_circle": #"\bgeograph|great[- ]circle|\bkm\b|kilomet"#,
        ])
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Compute Nei’s distance between populations", ["measure": .string("nei")]),
        RequestExample("Pairwise Phi_ST matrix", ["measure": .string("phi_st")]),
        RequestExample("Bray distance between individuals",
                       ["among": .string("individuals"), "measure": .string("bray")]),
        RequestExample("Geographic distance between populations", ["measure": .string("great_circle")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Is there isolation by distance?",
        "Phi_ST by locus",
    ]
}
