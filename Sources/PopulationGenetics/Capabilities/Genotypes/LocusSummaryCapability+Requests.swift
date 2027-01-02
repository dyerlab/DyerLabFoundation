//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusSummaryCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension LocusSummaryCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.count,
                   [RequestTerms.position, RequestTerms.byContig, RequestTerms.perLocus].joined(separator: "|"),
                   strength: .vague),
        RequestCue(kinds, strength: .vague, unless: RequestTerms.onlyAxis),
        RequestCue(RequestTerms.summary, #"\bloc(?:us|i)\b|\bmarkers?\b"#, strength: .vague,
                   unless: RequestTerms.onlyAxis),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = [.count, .position, .spread]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        let isDescription = !words.contains(RequestTerms.count)
            && words.contains(kinds + #"|\bsummar|\boverview\b|\bdescribe\b|\bhow many\b"#)
        guard !isDescription else { return options }
        if let output = words.output { options["output"] = output }
        let by = words.contains(RequestTerms.position) ? "position" : words.contains(RequestTerms.byContig) ? "contig"
            : words.contains(RequestTerms.distribution) ? "kind" : words.contains(RequestTerms.perLocus) ? "locus" : nil
        if by == "kind", options["output"] == nil { options["output"] = .string("plot") }
        // Two partitions at once are passed on, for the reader to refuse.
        let isByPopulation = words.contains(#"\b(?:by|per|each|every|and|within|in) (?:the |each )?(?:pop|site)"#)
        if let by { options["by"] = isByPopulation ? .list([by, "population"]) : .string(by) }
        return options
    }

    /// Why it can't do what the words ask.
    ///
    /// - Parameters:
    ///   - options: The options read.
    ///   - words: The words.
    /// - Returns: What to tell the person, or `nil` if nothing is wrong.
    static func problem(with options: [String: JSONValue], in words: RequestWords) -> String? {
        words.contains(RequestTerms.spread) && [.string("locus"), .string("position")].contains(options["by"])
            ? "There is one N at each locus, so it has no spread there. Ask for N by contig or the density of N across "
                + "loci." : nil
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Summarize the loci"),
        RequestExample("N ~ locus", ["by": .string("locus"), "output": .string("plot")]),
        RequestExample("What kinds of loci are there?"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Summarize the populations",
        "Plot Ae by locus",
    ]
}

private extension LocusSummaryCapability {

    /// What the loci are like.
    static let kinds = #"\b(?:kinds?|types?|sorts?) of (?:the )?(?:loc(?:us|i)|markers?)\b|"#
        + #"\bhow many (?:loci|markers)\b|\b(?:loci|markers) (?:per|by|on each|in each) "#
        + RequestTerms.contig + #"\b"#
}
