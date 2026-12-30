//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MatchProbabilityAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for match probabilities.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension MatchProbabilityAnalysis {

    /// Wording for a match probability.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "The probability that {relative} has the same genotype at {locusCount} loci was calculated from "
                + "the allele frequencies of {stratum}, multiplying across loci{correction}.",
            results: "The multilocus match probability was {probability} (1 in {oneIn}).")
    }

    /// The reference and how relatedness or structure was allowed for.
    ///
    /// - Parameter options: Unused; the calculation is analytic.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        [
            "relative": relationship.name,
            "locusCount": AnalysisReport.count(profile.entries.count),
            "stratum": stratum == ReferenceFrequencies.pooled ? "the reference population" : stratum,
            "correction": coancestry > 0
                ? " and correcting for population structure with a coancestry of "
                    + "\(AnalysisReport.number(coancestry)) (Balding & Nichols 1994)" : "",
        ]
    }
}
