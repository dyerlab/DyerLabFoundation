//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticStructureCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GeneticStructureCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"differentiat|\bamova\b|variance components?|\bf[_ -]?it\b|"#
                   + [GeneticTerms.theta, GeneticTerms.phi, GeneticTerms.gst, GeneticTerms.dest].joined(separator: "|"),
                   yieldsTo: ["genetic_isolation", "genetic_distance"]),
        RequestCue(#"\bdiffer|\bdiverge|(?:genetic|population) structure"#, strength: .general),
    ]

    /// The common ways of plotting it supports.
    static let plotSupport: PlotSupport = [.position, .spread]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        let isPrime = words.contains(GeneticTerms.gstPrime)
        // Φ_ST is of genotypes unless the words ask for gene copies.
        let isOfGeneCopies = words.contains(#"\bgene copies\b|\bhaplotypic\b"#)
        let isOfGenotypes = words.contains(#"\bfrom genotypes\b|\bsmouse\b|\b(?:one|single|1)[- ]level\b"#)
        // The AMOVA that has a level for individuals gives θ.
        let isNested = words.contains(#"\bindividuals? (?:nested )?within (?:the |each )?(?:pop|site|strat)|"#
                                     + #"\bnested\b|\b(?:two|2)[- ]level\b|\bwithin individuals\b"#)
        let statistics = [
            ("gst", !isPrime && words.contains(GeneticTerms.gst)), ("gst_prime", isPrime),
            ("dest", words.contains(GeneticTerms.dest)), ("theta", isNested || words.contains(GeneticTerms.theta)),
            ("phi_st_genotypes", isOfGenotypes || !isOfGeneCopies && words.contains(GeneticTerms.phi)),
            ("phi_st_gene_copies", isOfGeneCopies), ("f_is", words.contains(#"\bf[_ -]?is\b"#)),
            ("f_it", words.contains(#"\bf[_ -]?it\b"#)),
        ].filter(\.1).map(\.0)
        if !statistics.isEmpty { options["statistics"] = .list(statistics) }
        if words.contains(#"\bgstudio\b|\bmmod\b"#) { options["heterozygosity"] = .string("jost") }
        if words.contains(#"\bhierfstat\b"#) { options["heterozygosity"] = .string("nei_chesser") }
        if words.contains(RequestTerms.position) {
            options["output"] = .string("position")
        } else if words.contains(RequestTerms.byContig) {
            options["output"] = .string("contig")
        } else if words.contains(#"\bdensit|\bdistribution|"# + RequestTerms.plot) {
            options["output"] = .string("density")
        } else if words.contains(#"\btable\b|\btabulate"#) {
            options["output"] = .string("table")
        }
        if options["output"] == nil || options["output"] == .string("table"), words.contains(RequestTerms.perLocus) {
            options["by"] = .string("locus")
        }
        // One value over all loci is always tested. Values by locus are only if asked for.
        let components = ["phi_st_genotypes", "theta", "phi_st_gene_copies"]
        let isOverall = options["by"] == nil && [nil, .string("table")].contains(options["output"])
            && (statistics.isEmpty || statistics.count == 1 && components.contains(statistics[0]))
        if !isOverall, words.contains(#"\btest|\bsignifican|\bp[- ]?values?\b|\bpermut"#) {
            options["permutations"] = .integer(999)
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
        if options["output"] == .string("density"), let axis = words.unknownAxis {
            return "I don’t know how to put “\(axis)” on the x-axis. \(description.title) can be plotted by locus "
                + "position or contig."
        }
        return words.contains(RequestTerms.plot) && words.contains(RequestTerms.perPopulation)
            ? "Differentiation compares populations, so no population has a value of its own to plot. It can be "
                + "plotted by locus position or by contig." : nil
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Are the populations different?"),
        RequestExample("Estimate Phi_ST", ["statistics": .list(["phi_st_genotypes"])]),
        RequestExample("Estimate theta", ["statistics": .list(["theta"])]),
        RequestExample("Plot the distribution of theta across loci",
                       ["output": .string("density"), "statistics": .list(["theta"])]),
        RequestExample("Phi_ST by locus", ["by": .string("locus"), "statistics": .list(["phi_st_genotypes"])]),
        RequestExample("Run an AMOVA with individuals within populations", ["statistics": .list(["theta"])]),
        RequestExample("Plot the density of G'st", ["output": .string("density"), "statistics": .list(["gst_prime"])]),
        RequestExample("Phi_ST from gene copies", ["statistics": .list(["phi_st_gene_copies"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Compute a pairwise Fst matrix",
        "Fst against geographic distance",
        "Filter loci where theta < 1",
        "Fst against He",
    ]
}
