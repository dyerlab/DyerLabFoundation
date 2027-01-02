//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension OutlierCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\boutliers?\b|"#
                   + #"\b(?:under|for|of|natural|balancing|divergent|directional|diversifying) selection\b|"#
                   + #"\bfdist2?\b|\blositan\b|\boutflank\b|"#
                   // Fst against He is how they are looked for.
                   + #"(?:\bf[_ -]?st\b|\btheta\b)\s*(?:plot )?(?:by|vs\.?|versus|against)\s+"#
                   + #"(?:he\b|(?:expected )?heterozygosity)"#, strength: .only),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "simulations": [#"(\d[\d,]*)\s*(?:neutral )?simulat\w*(?: loci)?"#],
        "threshold": [#"\b(?:q|fdr|false discovery rate)\s*(?:value )?(?:of|=|<=?|≤|at|below|under)?\s*(0?\.\d+)"#],
        "populations_genotyped": [#"(\d+(?:\.\d+)?)\s*(?:%|percent)\s*(?:of )?(?:the |all |my )*(?:pop\w*|sites?)"#],
        "minimum_adults": [#"\bminimum (?:of )?(\d+)\s*(?:adults?|individuals?|samples?|genotypes?)\b"#],
        "minimum_he": [#"\bminimum he (?:of |= ?)?(0?\.\d+)"#],
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = .position

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        // Only the island model looks for loci that differ too little, as balancing selection makes them.
        options["methods"] = words.choices([
            "chi_square": #"\boutflank\b|\bchi\b|chi[- ]?squared?|χ"#,
            "island_model": #"\bfdist2?\b|\blositan\b|\bisland\b|\bsimulat|\bbalancing\b|\blow(?:er)?\b"#,
        ])
        options["output"] = words.choice([
            "position": RequestTerms.position + "|" + RequestTerms.byContig,
            "table": RequestTerms.table + #"|\b(?:every|each|all) loc(?:us|i)\b"#,
        ])
        return options
    }

    /// Why it can't do what the words ask.
    ///
    /// - Parameters:
    ///   - options: The options read.
    ///   - words: The words.
    /// - Returns: What to tell the person, or `nil` if nothing is wrong.
    static func problem(with options: [String: JSONValue], in words: RequestWords) -> String? {
        if let model = words.firstMatch(#"\bstepwise\b|\bsmm\b|\binfinite[- ]alleles?\b|\biam\b"#) {
            return "“\(model)” can’t be used here. Outliers are looked for among loci with two alleles, which need no "
                + "model of mutation."
        }
        if words.contains(RequestTerms.exclusion + #"|\bkeep\b"#) {
            return "I can find the outlier loci, but not choose by them. Find them first, then name those to remove, "
                + "such as “remove L01 and L02”."
        }
        return words.contains(RequestTerms.spread)
            ? "\(description.title) can’t be drawn as a density. Differentiation can, such as “density of Fst”." : nil
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Find the outlier loci"),
        RequestExample("Outlier loci with OutFLANK", ["methods": .list(["chi_square"])]),
        RequestExample("Outlier loci by position", ["output": .string("position")]),
        RequestExample("Find outlier loci with 75% of populations genotyped", ["populations_genotyped": .number(0.75)]),
        RequestExample("Which loci are under selection?"),
        RequestExample("Fst against He"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Density of Fst",
        "Filter loci by MAF > 0.05",
    ]
}
