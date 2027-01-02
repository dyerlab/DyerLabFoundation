//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationMapCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import PresentationZen

public extension PopulationMapCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.map, isAlongside: true),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = .count

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        options["size"] = .oneOrSeveral(DiversityWords.sizes(in: words, .populationNumbers, individuals: "individuals"))
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Map the populations sized by He", ["size": .string("He")]),
        RequestExample("Map the populations"),
        RequestExample("Map the sample sizes", ["size": .string("individuals")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot He by latitude",
    ]
}
