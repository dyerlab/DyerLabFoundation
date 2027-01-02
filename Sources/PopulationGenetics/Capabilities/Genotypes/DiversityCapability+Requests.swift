//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import PresentationZen

public extension DiversityCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"heterozyg|\bhe\b|\bho\b|\bae\b|richness|\balleles?\b|\bf[_ -]?is\b|\binbre|"#
                   + #"\bdiversity\b|\bshannon\b|\ba95\b|\bpe\b|\bpex\b|\bpolymorphic index\b|"#
        + #"\bexclusion probabilit|\bpaternity exclusion\b|"#
                    + DiversityWords.minorAllele, yieldsTo: ["rarefaction", "allele_frequencies", "population_map"]),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = [.count, .position, .spread]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:], text = words
        // In "Fis ~ Ho", Ho is the x-axis rather than another statistic to estimate.
        let axis = text.take(GeneticTerms.againstDiversity)
            ?? (text.contains(GeneticTerms.relation) ? text.take(GeneticTerms.relatedDiversity) : nil)
        if let axis = axis?[1].trimmingCharacters(in: .whitespaces) {
            let named = DiversityWords.statistics(in: RequestWords(axis.lowercased() == "a" ? "alleles" : axis))
            options["against"] = named.count == 1 ? .string(named[0]) : .list(named)
        }
        let statistics = DiversityWords.statistics(in: text)
        if !statistics.isEmpty { options["statistics"] = .list(statistics) }
        let isDistribution = text.contains(RequestTerms.distribution)
        let isPosition = text.contains(RequestTerms.position)
        let isByLocus = !isDistribution && !isPosition && text.contains(RequestTerms.perLocus)
        // "How inbred are my populations?" also asks about each.
        let isByPopulation = text.contains(#"\b(?:by|per|each|every|among|across|between|within|in|for)"#
                                           + #"(?: the| all| my| each)? (?:pop|site)|\b(?:populations|pops|sites)\b"#)
        let isByContig = !isPosition && text.contains(RequestTerms.byContig)
        if let grouping = words.names(.populationGroupings).first {
            // Two partitions at once are passed on, for the reader to refuse.
            let isSecond = text.contains(#"(?:\band|,)\s+(?:by\s+)?(?:pop|site|loc(?:us|i)|marker)"#)
            options["by"] = isByLocus || isByPopulation || isPosition || isByContig || isSecond
                ? .list([grouping,
                       isPosition ? "position" : isByContig ? "contig" : isByLocus ? "locus" : "population"])
                : .string(grouping)
        } else if isPosition || isByContig {
            let by = isPosition ? "position" : "contig"
            options["by"] = isByPopulation ? .list([by, "population"]) : .string(by)
        } else if isDistribution, !isByPopulation {
            options["by"] = .string("none")
        } else if isByLocus || isByPopulation {
            options["by"] = .string(isByLocus ? (isByPopulation ? "population_and_locus" : "locus") : "population")
        }
        if let output = text.output { options["output"] = output }
        if options["by"] == .string("population"), text.contains(GeneticTerms.amongPopulations),
           !text.contains(#"\bviolins?\b"#) {
            options["output"] = .string("density")
        } else if options["output"] == .string("plot"), text.contains(RequestTerms.means) {
            options["output"] = .string("bars")
        } else if options["output"] == nil, let by = options["by"], by != .string("none"),
                  text.contains(RequestTerms.spread) {
            options["output"] = .string("plot")
        }
        if let axis = [("latitude", RequestTerms.latitude), ("longitude", RequestTerms.longitude)]
            .first(where: { text.contains($0.1) })?.0 {
            options["by"] = .string(axis)
            // Against an axis, the trend is what is asked for.
            // Each point there is already a mean over loci.
            if options["output"] == nil || options["output"] == .string("bars") { options["output"] = .string("plot") }
        }
        if options["against"] != nil {
            if options["output"] != .string("table") { options["output"] = .string("plot") }
            if options["by"] == .string("none") { options["by"] = nil }
            return options
        }
        if text.contains(RequestTerms.byCount) {
            // Each point is a population, so any other partition is one too many. "At locus L05" isn't a partition.
            let isOneLocus = !words.names(.loci).isEmpty
                && !text.contains(#"\b(?:by|per|each|every) (?:loc(?:us|i)|marker)"#)
            let other = options["by"].flatMap { by -> String? in
                guard case .string(let by) = by, !["none", "population"].contains(by) else { return nil }
                return ["locus", "population_and_locus"].contains(by) ? (isOneLocus ? nil : "locus") : by
            }
            if case .array? = options["by"] { return options }
            options["by"] = other.map { .list(["sample size", $0]) } ?? .string("sample_size")
            if options["output"] != .string("table") { options["output"] = .string("plot") }
        }
        return options
    }

    /// Why it can't do what the words ask.
    ///
    /// - Parameters:
    ///   - options: The options read.
    ///   - words: The words.
    /// - Returns: What to tell the person, or `nil` if nothing is wrong.
    static func problem(with options: [String: JSONValue], in words: RequestWords) -> String? {
        let isSpread = words.contains(RequestTerms.spread)
        // "~" was read as "plot by". An x-axis that nothing understood mustn't go unmentioned.
        if options["by"] == nil, options["against"] == nil, let axis = words.unknownAxis {
            return "I don’t know how to put “\(axis)” on the x-axis. \(description.title) can be plotted against "
                + "another statistic (Fis ~ Ho), population, a grouping, latitude, longitude, N, "
        + "locus position or contig."
        }
        if options["by"] != .string("sample_size"), words.contains(RequestTerms.count) {
            return "N can be plotted on its own, such as “N ~ latitude” or “N ~ locus position”, or a statistic "
                + "against it, such as “He ~ N”."
        }
        if isSpread, options["against"] != nil {
            return "One statistic against another is a scatter plot, with a point for each locus or population, so "
                + "it has no density."
        }
        let single: [JSONValue] = ["locus", "position", "population_and_locus", "latitude", "longitude", "sample_size"]
            .map(JSONValue.string)
        return isSpread && options["by"].map(single.contains) == true
            ? "A density or violin needs many values in each group, such as by population or by contig." : nil
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Plot He by population",
                       ["by": .string("population"), "output": .string("plot"), "statistics": .list(["He"])]),
        RequestExample("Estimate Ae", ["statistics": .list(["Ae"])]),
        RequestExample("Plot Fis ~ Ho",
                       ["against": .string("Ho"), "output": .string("plot"), "statistics": .list(["Fis"])]),
        RequestExample("Plot Fis ~ Ho by population",
                       ["against": .string("Ho"), "by": .string("population"), "output": .string("plot"),
                        "statistics": .list(["Fis"])]),
        RequestExample("Plot the distribution of Fis across populations",
                       ["by": .string("population"), "output": .string("density"), "statistics": .list(["Fis"])]),
        RequestExample("He ~ N",
                       ["by": .string("sample_size"), "output": .string("plot"), "statistics": .list(["He"])]),
        RequestExample("Plot MAF by locus",
                       ["by": .string("locus"), "output": .string("plot"), "statistics": .list(["MAF"])]),
        RequestExample("Ae by population", ["by": .string("population"), "statistics": .list(["Ae"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Compare allelic richness at equal sample sizes",
        "Show the allele frequencies at LTRS",
        "Map the populations sized by He",
        "Filter loci by MAF > 0.05",
    ]
}
