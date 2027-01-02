//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticIsolationCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GeneticIsolationCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(GeneticTerms.isolation),
        RequestCue(GeneticTerms.distanceMeasure, RequestTerms.space),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        options["measure"] = words.choice(GeneticTerms.measures)
        options["against"] = words.choice([
            "latitude": RequestTerms.latitude, "longitude": RequestTerms.longitude,
            "distance": #"\bgeograph|\bkm\b|kilomet|great[- ]circle"#,
        ])
        if words.contains(#"\bln\b|\blog"#) { options["log_distance"] = .bool(true) }
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Are populations farther apart more genetically different?"),
        RequestExample("Is there isolation by distance?"),
        RequestExample("Nei's distance against geographic distance",
                       ["against": .string("distance"), "measure": .string("nei")]),
        RequestExample("Does genetic distance increase with latitude?", ["against": .string("latitude")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Compute Nei’s distance between populations",
        "Are the populations different?",
    ]
}
