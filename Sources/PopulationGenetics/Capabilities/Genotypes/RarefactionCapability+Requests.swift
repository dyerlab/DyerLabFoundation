//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RarefactionCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import PresentationZen

public extension RarefactionCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\braref|\bequal sample sizes?\b"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "draws": [#"(\d[\d,]*)\s*(?:random )?draws?\b"#],
        "size": [#"(\d+)\s*(?:individuals?|samples?|adults?)\b"#, #"\bsizes?\s*(?:of|=)?\s*(\d+)"#],
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = .count

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        DiversityWords.statistics(in: words).first.map { ["statistic": .string($0)] } ?? [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Compare allelic richness at equal sample sizes", ["statistic": .string("A")]),
        RequestExample("Rarefy Ae to 5 individuals", ["size": .integer(5), "statistic": .string("Ae")]),
        RequestExample("Rarefaction of He with 99 draws", ["draws": .integer(99), "statistic": .string("He")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Allelic richness by population",
    ]
}
