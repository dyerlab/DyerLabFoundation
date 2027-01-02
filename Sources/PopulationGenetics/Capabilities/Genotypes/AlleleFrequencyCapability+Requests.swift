//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AlleleFrequencyCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension AlleleFrequencyCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"(?<!\bminor )\ballel\w* frequenc|\bfrequenc\w* of\b.*\ballele"#),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        words.contains(#"\b(?:by|per|each|every|across|among|within)\b.*\b(?:pop|site)"#)
            ? ["by": .string("population")] : [:]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Show the allele frequencies at LTRS by population",
                       ["by": .string("population"), "loci": .list(["LTRS"])]),
        RequestExample("Allele frequencies at EN", ["loci": .list(["EN"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot MAF by locus",
        "Number of alleles by population",
    ]
}
