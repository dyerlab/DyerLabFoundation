//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationSummaryCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension PopulationSummaryCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(RequestTerms.summary, strength: .vague, unless: RequestTerms.onlyAxis,
                   yieldsTo: ["locus_summary", "population_map"]),
        // "Plot N by population" has no word for a summary.
        RequestCue(RequestTerms.plot, RequestTerms.count, strength: .vague, unless: RequestTerms.onlyAxis,
                   yieldsTo: ["locus_summary", "population_map"]),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = .count

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        options["output"] = words.output
        options["by"] = words.names(.populationGroupings).first.map(JSONValue.string)
        if options["by"] == nil, options["output"] == .string("plot") {
            options["by"] = words.choice(["latitude": RequestTerms.latitude, "longitude": RequestTerms.longitude])
        }
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Summarize the populations"),
        RequestExample("N ~ latitude", ["by": .string("latitude"), "output": .string("plot")]),
        RequestExample("How many individuals were sampled?"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Summarize the loci",
        "He ~ N",
    ]
}
