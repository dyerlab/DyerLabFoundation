//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MatchProbabilityOutcome.swift
//  PopulationGenetics
//
//  The match probability of a multilocus genotype, by locus and overall.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// How probable it is that a second individual has the same multilocus genotype.
public struct MatchProbabilityOutcome: AnalysisOutcome {

    /// The reference stratum.
    public let stratum: String

    /// One row per genotyped locus.
    public let loci: [LocusMatchProbability]

    /// How the second individual is related to the first.
    public let relationship: GeneticRelationship

    /// `AnalysisType.matchProbability`.
    public var analysisType: AnalysisType { .matchProbability }

    /// `AnalysisType.matchProbability`'s tag.
    public var tag: AnalysisTag { AnalysisType.matchProbability.tag }

    /// The probability of a match at every locus: the product across loci.
    public var statistic: Double { loci.reduce(1) { $0 * $1.probability } }

    /// The multilocus probability, and the number of individuals among whom one match is expected.
    public var resultsValues: [String: String] {
        let scientific = FloatingPointFormatStyle<Double>.number.notation(.scientific).precision(.significantDigits(3))
            .locale(Locale(identifier: "en_US_POSIX"))
        return [
            "probability": statistic.formatted(scientific),
            "oneIn": statistic > 0 ? (1 / statistic).formatted(scientific) : "infinity",
        ]
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - stratum: The reference stratum.
    ///   - loci: One row per locus.
    ///   - relationship: The second individual's relationship to the first.
    public init(stratum: String, loci: [LocusMatchProbability], relationship: GeneticRelationship) {
        self.stratum = stratum
        self.loci = loci
        self.relationship = relationship
    }
}
