//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension HardyWeinbergCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bhwe?\b|\bhardy|\bweinberg\b|\bequilibrium\b"#),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = .spread

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        options["test"] = words.choice(["chi_square": #"\bchi\b|chi[- ]?squared?|χ"#, "exact": #"\bexact\b"#])
        options["table"] = words.choice([
            "summary": #"\bsummar|\bhistogram\b|\bdistribution\b"#,
            "tests": #"\bevery test\b|\ball (?:the )?tests\b|\b(?:by|per|each|every) pop"#,
            "locus": RequestTerms.table + #"|\b(?:by|per|each|every) locus\b"#,
        ])
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Test all loci for HWE"),
        RequestExample("Hardy-Weinberg chi-square test", ["test": .string("chi_square")]),
        RequestExample("Summarize the HWE tests", ["table": .string("summary")]),
        RequestExample("HWE by population", ["table": .string("tests")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "How inbred are my populations?",
    ]
}
