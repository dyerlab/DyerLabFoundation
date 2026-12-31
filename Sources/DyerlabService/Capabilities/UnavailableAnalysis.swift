//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  UnavailableAnalysis.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// An analysis people often ask for that no capability does.
///
/// Told only what can be done, a small model answers such a request with something related. Naming what can't be done
/// gives it, and an app that reads requests, a way to say so.
public struct UnavailableAnalysis: Hashable, Sendable {
    /// What it is, as it reads in a list.
    public var title: String
    /// The words that ask for it, as a regular expression for lower-case text; or `nil` if none do so unmistakably.
    public var terms: String?
    /// What it could be mistaken for, if something here is close, as a sentence.
    public var note: String?

    /// Creates an entry.
    ///
    /// - Parameters:
    ///   - title: What it is, as it reads in a list.
    ///   - terms: The words that ask for it, as a regular expression (default `nil`).
    ///   - note: What it could be mistaken for, as a sentence (default `nil`).
    public init(_ title: String, terms: String? = nil, note: String? = nil) {
        self.title = title
        self.terms = terms
        self.note = note
    }

    /// What DyerlabFoundation's catalog doesn't offer.
    public static let standard = [
        UnavailableAnalysis("trees (neighbor-joining, UPGMA, phylogenies)",
                            terms: #"neighbou?r[- ]joining|\bupgma\b|\bnj\b|\btrees?\b"#),
        UnavailableAnalysis("effective population size (Ne)", terms: #"\beffective population size\b"#,
                            note: "Ae, the effective number of alleles, isn’t Ne."),
        UnavailableAnalysis("tests for bottlenecks", terms: #"\bbottlenecked?\b"#),
        UnavailableAnalysis("tests for outlier loci or loci under selection",
                            terms: #"\boutliers?\b|\boutflank\b|\bfdist2?\b|\blositan\b|"#
                                + #"\b(?:under|natural|balancing|divergent|directional|diversifying) selection\b"#,
                            note: "Fst at each locus is an estimate, not a test of selection."),
        UnavailableAnalysis("Mantel tests and isolation by distance",
                            terms: #"\bmantel\b|\bibg?d\b|\bisolat(?:ion|ed) by\b"#,
                            note: "Genetic and geographic distances can be computed, but not tested against each other."),
        UnavailableAnalysis("linkage disequilibrium", terms: #"\blinkage\b"#),
        UnavailableAnalysis("relatedness or kinship of individuals", terms: #"\brelatedness\b|\bkinship\b"#),
        UnavailableAnalysis("parentage, paternity or outcrossing rates",
                            terms: #"\bpaternity\b|\bparentage\b|\boutcrossing\b"#),
        UnavailableAnalysis("spatial autocorrelation", terms: #"\bautocorrelation\b"#),
        UnavailableAnalysis("simulated populations", terms: #"\bsimulat(?:e|ed|es|ing|ion of)\b(?! (?:neutral )?loci)"#),
    ]
}
