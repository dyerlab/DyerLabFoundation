//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for the assignment test.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AssignmentAnalysis {

    /// Wording for the assignment test.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "Individuals were assigned to the stratum in which their genotype at {locusCount} loci was most "
                + "probable (Paetkau et al. 1995), among {strataCount} strata and with equal priors. {leaveOneOut} "
                + "{missingAlleles}{inbreeding}",
            results: "Of {assignedCount} individuals, {correctCount} ({accuracy}%) were assigned to the stratum they "
                + "were sampled in, against {expected}% expected by chance.")
    }

    /// The sample and the genotype model.
    ///
    /// - Parameter options: Unused; the test is analytic.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        [
            "locusCount": AnalysisReport.count(locusCount),
            "strataCount": AnalysisReport.count(strata.count),
            "leaveOneOut": leavesOneOut
                ? "Each individual was left out of its own stratum's allele frequencies."
                : "Each individual's own genotype was included in its stratum's allele frequencies.",
            "missingAlleles": model.missingAlleleSentence,
            "inbreeding": model.inbreedingSentence,
        ]
    }
}
