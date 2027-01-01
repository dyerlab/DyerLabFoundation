//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MatchProbabilityAnalysis.swift
//  PopulationGenetics
//
//  The probability that a second individual has the same multilocus genotype: the product rule, Balding and
//  Nichols's (1994) correction for population structure, and relatives. A port of gstudio's
//  match_probability(). Fixture: Fixtures/generate_assignment_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// The probability that another individual has the same multilocus genotype as this one, as used to weigh a DNA match.
///
/// For an unrelated member of a randomly mating population it is the genotype's Hardy–Weinberg frequency. A coancestry
/// θ (equivalent to F_ST) corrects it for population structure; the National Research Council (1996) suggested 0.01
/// for most human populations and 0.03 for small, isolated ones.
public struct MatchProbabilityAnalysis: Analysis {

    /// `AnalysisType.matchProbability`.
    public static let analysisType: AnalysisType = .matchProbability

    /// The genotype to match.
    public let profile: GenotypeProfile

    /// The reference stratum.
    public let stratum: String

    /// The coancestry coefficient, θ.
    public let coancestry: Double

    /// How the second individual is related to the first.
    public let relationship: GeneticRelationship

    /// The frequency given to an allele the reference lacks.
    public let minimumFrequency: Double

    /// Each genotype's allele frequencies, before the minimum is applied.
    private let frequencies: [(Double, Double)]

    /// Warns about alleles that the reference lacks.
    public var notes: [AnalysisNote] {
        zip(profile.entries, frequencies).flatMap { entry, pair in
            Set([(entry.first, pair.0), (entry.second, pair.1)].filter { $0.1 == 0 }.map(\.0)).sorted().map { allele in
                AnalysisNote(.warning, "Allele \(allele) at \(entry.locus) isn't in the reference frequencies, so it "
                             + (minimumFrequency > 0
                                ? "was given a frequency of \(AnalysisReport.number(minimumFrequency))."
                                : "makes the match probability 0 for an unrelated individual; "
                                    + "set a minimum frequency."))
            }
        }
    }

    /// Creates the analysis.
    ///
    /// - Parameters:
    ///   - profile: The genotype to match.
    ///   - reference: The reference population's allele frequencies, with every locus of the profile.
    ///   - stratum: The reference stratum, or `nil` for the only one.
    ///   - coancestry: θ (default 0, the product rule), at least 0 and less than 1. It applies to unrelated
    ///     individuals only.
    ///   - relationship: How the second individual is related to the first (default ``GeneticRelationship/unrelated``).
    ///   - minimumFrequency: The frequency given to an allele the reference lacks (default 0). The National Research
    ///     Council suggests 5/2N for a database of N people.
    /// - Returns: `nil` if the profile is empty or has a locus the reference lacks, the stratum is unknown or
    ///   ambiguous, or the coancestry is out of range or combined with a relative.
    public init?(profile: GenotypeProfile, reference: ReferenceFrequencies, stratum: String? = nil,
                 coancestry: Double = 0, relationship: GeneticRelationship = .unrelated,
                 minimumFrequency: Double = 0) {
        guard !profile.entries.isEmpty, (0..<1).contains(coancestry), (0..<1).contains(minimumFrequency),
              coancestry == 0 || relationship == .unrelated,
              let name = stratum ?? (reference.strata.count == 1 ? reference.strata.first : nil),
              let index = reference.strata.firstIndex(of: name) else { return nil }
        var frequencies: [(Double, Double)] = []
        for entry in profile.entries {
            guard let p = reference.frequencies(of: entry.first, atLocus: entry.locus),
                  let q = reference.frequencies(of: entry.second, atLocus: entry.locus) else { return nil }
            frequencies.append((p[index], q[index]))
        }
        self.profile = profile
        self.stratum = name
        self.coancestry = coancestry
        self.relationship = relationship
        self.minimumFrequency = minimumFrequency
        self.frequencies = frequencies
    }

    /// Computes the probability at each locus and their product.
    ///
    /// - Parameter options: Unused; the calculation is analytic.
    /// - Returns: The match probabilities.
    public func run(options: AnalysisOptions) -> MatchProbabilityOutcome? {
        let loci = zip(profile.entries, frequencies).map { entry, pair in
            LocusMatchProbability(locus: entry.locus, genotype: entry.genotype,
                                  probability: probability(max(pair.0, minimumFrequency),
                                                           max(pair.1, minimumFrequency),
                                                           isHomozygote: entry.isHomozygote))
        }
        return MatchProbabilityOutcome(stratum: stratum, loci: loci, relationship: relationship)
    }

    /// One locus's match probability.
    ///
    /// - Parameters:
    ///   - p: The first allele's frequency.
    ///   - q: The second allele's frequency.
    ///   - isHomozygote: Whether the alleles are the same.
    /// - Returns: The probability.
    private func probability(_ p: Double, _ q: Double, isHomozygote: Bool) -> Double {
        if coancestry > 0 {
            let theta = coancestry, denominator = (1 + theta) * (1 + 2 * theta)
            return isHomozygote
                ? (2 * theta + (1 - theta) * p) * (3 * theta + (1 - theta) * p) / denominator
                : 2 * (theta + (1 - theta) * p) * (theta + (1 - theta) * q) / denominator
        }
        let sharingNone = isHomozygote ? p * p : 2 * p * q
        let sharingOne = isHomozygote ? p : (p + q) / 2
        return relationship.sharingTwo + relationship.sharingOne * sharingOne
            + relationship.sharingNone * sharingNone
    }
}
