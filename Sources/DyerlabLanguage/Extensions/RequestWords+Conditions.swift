//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestWords+Conditions.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation
import PopulationGenetics

extension RequestWords {

    /// Why some conditions can't be used.
    struct Problem: Error {
        /// What to tell the user.
        let message: String
    }

    /// Takes every condition on populations or loci.
    ///
    /// - Parameter profile: The dataset's profile, for what its populations can be chosen by.
    /// - Returns: The conditions, or why they can't be used.
    mutating func takeConditions(in profile: DatasetProfile) -> Result<[RequestCondition], Problem> {
        // A fact can be called "size" or "band latitude", so the dataset's own names come first.
        let own = takeGroupConditions(in: profile) + takeFactConditions(in: profile) + takeLocusConditions()
        let number = #"(-?\d+(?:\.\d+)?)"#
        let axis = #"\b(lat|lon)(?:g|itudes?|gitudes?)?\b"#
        let comparison = #"(>=|<=|≥|≤|>|<|at least|at most|no (?:more|fewer|less|greater) than|"#
            + #"(?:greater|more|less|fewer|higher|lower) than(?: or equal to)?|above|below|over|under)"#
        let individuals = #"(?:individual|sample|genotype|adult|organism|member|plant|animal)s?\b"#
        if contains(number + #"\s*°?\s*[SW]\b"#), !contains(#"\d\s*(?:south|west)"#) {
            return .failure(Problem(message: "Give coordinates in signed decimal degrees: negative for south "
                + "and west."))
        }
        var conditions: [RequestCondition] = []
        func add(_ quantity: String, _ comparison: String, _ value: String) {
            conditions.append(RequestCondition(quantity: quantity, test: .number(comparison: comparison,
                value: Double(value) ?? 0)))
        }
        func axisName(_ word: String) -> String { word.lowercased().hasPrefix("lat") ? "latitude" : "longitude" }
        while let match = take(axis + #"\s*(?:is |are )?between\s*"# + number + #"\s*(?:and|to|-)\s*"# + number) {
            let limits = [match[2], match[3]].sorted { (Double($0) ?? 0) < (Double($1) ?? 0) }
            add(axisName(match[1]), "at_least", limits[0])
            add(axisName(match[1]), "at_most", limits[1])
        }
        while let match = take(axis + #"\s*(?:is |are )?\s*"# + comparison + #"\s*"# + number) {
            add(axisName(match[1]), Self.comparison(match[2]), match[3])
        }
        while let match = take(comparison + #"\s*"# + axis + #"\s*"# + number) {
            add(axisName(match[2]), Self.comparison(match[1]), match[3])
        }
        while let match = take(comparison + #"\s*"# + number + #"\s*(?:°|degrees?)?\s*"#
            + #"(north|east|n|e|latitude|longitude)\b"#) {
            let isLatitude = match[3].lowercased().hasPrefix("n") || match[3].lowercased() == "latitude"
            add(isLatitude ? "latitude" : "longitude", Self.comparison(match[1]), match[2])
        }
        while let match = take(#"\b(north|south|east|west) of (?:latitude |longitude )?"# + number
                               + #"(?:\s*(?:°|degrees?))?"#) {
            let direction = match[1].lowercased()
            add(direction == "north" || direction == "south" ? "latitude" : "longitude",
                direction == "north" || direction == "east" ? "greater_than" : "less_than", match[2])
        }
        while let match = take(comparison + #"\s*(\d+)\s*"# + individuals) {
            add("individuals", Self.comparison(match[1]), match[2])
        }
        while let match = take(#"(\d+)\s*or\s*(more|fewer|less)\s*"# + individuals) {
            add("individuals", match[2].lowercased() == "more" ? "at_least" : "at_most", match[1])
        }
        while let match = take(#"\b(?:n|sizes?)\s*(?:is |are )?\s*"# + comparison + #"\s*(\d+)"#) {
            add("individuals", Self.comparison(match[1]), match[2])
        }
        return .success(own + conditions)
    }

    /// Takes conditions on the values at each locus, such as "MAF > 0.05" and "theta is between 0.499 and 0.501".
    private mutating func takeLocusConditions() -> [RequestCondition] {
        let number = #"(-?(?:\d+(?:\.\d+)?|\.\d+)\s*%?)"#
        let comparison = #"(>=|<=|≥|≤|>|<|at least|at most|no (?:more|less|greater|lower|higher) than|"#
            + #"(?:greater|more|less|higher|lower) than(?: or equal to)?|above|below|over|under)"#
        func value(_ text: String) -> Double {
            let digits = text.filter { !$0.isWhitespace && $0 != "%" }
            return (Double(digits) ?? 0) / (text.hasSuffix("%") ? 100 : 1)
        }
        var conditions: [RequestCondition] = []
        for (quantity, name) in [("MAF", #"(?:\bmaf\b|\bminor allele frequenc(?:y|ies)\b)"#),
                                 ("Ae", #"(?:\bae\b|\beffective (?:number of )?alleles\b)"#),
                                 ("theta", "(?:" + GeneticTerms.theta + ")"),
                                 ("phi_st_genotypes", "(?:" + GeneticTerms.phi + ")"),
                                 ("gst_prime", "(?:" + GeneticTerms.gstPrime + ")"),
                                 ("gst", "(?:" + GeneticTerms.gst + ")"),
                                 ("dest", "(?:" + GeneticTerms.dest + ")"),
                                 ("He", #"(?:\bhe\b|\bexpected heterozygosity\b)"#),
                                 ("Ho", #"(?:\bho\b|\bobserved heterozygosity\b)"#),
                                 ("Fis", #"(?:\bf[_ -]?is\b)"#)] {
            let lead = name + #"\s*(?:values?\s*)?(?:is |are |of |was )?\s*"#
            while let match = take(lead + #"(?:between|from)\s*"# + number + #"\s*(?:and|to|-)\s*"# + number) {
                let ends = [value(match[1]), value(match[2])].sorted()
                conditions.append(RequestCondition(quantity: quantity,
                                                   test: .locus(comparison: "between", value: ends[0],
                                                                                    upper: ends[1])))
            }
            while let match = take(lead + comparison + #"\s*"# + number) {
                conditions.append(RequestCondition(quantity: quantity, test: .locus(
                    comparison: Self.comparison(match[1]), value: value(match[2]), upper: nil)))
            }
        }
        return conditions
    }

    /// Takes conditions on numbers the populations were decorated with, such as "elevation > 500".
    private mutating func takeFactConditions(in profile: DatasetProfile) -> [RequestCondition] {
        let number = #"(-?\d{1,3}(?:,\d{3})+(?:\.\d+)?|-?\d+(?:\.\d+)?)"#
        let comparison = #"(>=|<=|≥|≤|>|<|==?|at least|at most|no (?:more|fewer|less|greater|lower|higher) than|"#
            + #"(?:greater|more|less|fewer|higher|lower) than(?: or equal to)?|above|below|over|under|"#
            + #"equal to|equals|is|are)"#
        func value(_ text: String) -> Double { Double(text.replacingOccurrences(of: ",", with: "")) ?? 0 }
        var conditions: [RequestCondition] = []
        func add(_ name: String, _ comparison: String, _ value: Double) {
            conditions.append(RequestCondition(quantity: name, test: .number(comparison: comparison, value: value)))
        }
        for name in Self.longestFirst(profile.names[.populationNumbers]) {
            let fact = Self.pattern(for: name)
            while let match = take(fact + #"\s*(?:is |are )?between\s*"# + number + #"\s*(?:and|to|-)\s*"# + number) {
                let limits = [value(match[1]), value(match[2])].sorted()
                add(name, "at_least", limits[0])
                add(name, "at_most", limits[1])
            }
            while let match = take(fact + #"\s*(?:is |are )?\s*"# + comparison + #"\s*"# + number) {
                add(name, Self.comparison(match[1]), value(match[2]))
            }
        }
        return conditions
    }

    /// Takes conditions on groups of populations, such as "Cluster is SonB or CBP" and "the Lower basin".
    private mutating func takeGroupConditions(in profile: DatasetProfile) -> [RequestCondition] {
        let groups = Self.longestFirst(profile.names[.populationGroups])
        guard !groups.isEmpty else { return [] }
        func list(_ groups: [String]) -> String {
            let one = "(?:" + groups.map { Self.pattern(for: $0) }.joined(separator: "|") + ")"
            return "(" + one + #"(?:\s*(?:,\s*(?:and\s|or\s)?|and\s|or\s|&)\s*"# + one + ")*)"
        }
        // "3 clusters" is a number of them, not the one named 3.
        let words = groups.filter { Double($0) == nil }
        func named(in text: String) -> [String] {
            var text = RequestWords(text)
            return groups.compactMap { name in
                text.take(Self.pattern(for: name), leaving: "|") == nil ? nil : name
            }.sorted()
        }
        var conditions: [RequestCondition] = []
        for name in Self.longestFirst(profile.names[.populationGroupings]) {
            let grouping = Self.pattern(for: name, isPlural: true)
            while let match = take(grouping
                + #"\s*(is not|isn't|are not|aren't|not in|!=|<>|is in|is|are|in|==?|:)?\s*(?:the\s+)?"#
                + list(groups)) {
                let isNegated = [" not", "not ", "n't", "!=", "<>"].contains { match[1].lowercased().contains($0) }
                conditions.append(RequestCondition(quantity: name,
                                                      test: .groups(named(in: match[2]), isNegated: isNegated)))
            }
            while !words.isEmpty, let match = take(list(words) + #"\s+"# + grouping) {
                conditions.append(RequestCondition(quantity: name,
                                                      test: .groups(named(in: match[1]), isNegated: false)))
            }
        }
        return conditions
    }

    /// The comparison some words or a sign stand for.
    private static func comparison(_ words: String) -> String {
        switch words.lowercased() {
        case ">=", "≥", "at least", "no fewer than", "no less than", "no lower than", "greater than or equal to",
            "more than or equal to",
             "higher than or equal to": "at_least"
        case "<=", "≤", "at most", "no more than", "no greater than", "no higher than",
             "less than or equal to", "fewer than or equal to",
             "lower than or equal to": "at_most"
        case ">", "greater than", "more than", "higher than", "above", "over": "greater_than"
        case "=", "==", "equal to", "equals", "is", "are": "equal_to"
        default: "less_than"
        }
    }
}
