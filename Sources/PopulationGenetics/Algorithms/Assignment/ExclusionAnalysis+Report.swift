//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExclusionAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for the exclusion test.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension ExclusionAnalysis {

    /// Wording for the exclusion test.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "Whether each individual belonged to the stratum it was sampled in was tested by comparing the "
                + "log-likelihood of its genotype at up to {locusCount} loci with those of {iterations} genotypes "
                + "simulated from that stratum's allele frequencies (Cornuet et al. 1999). {leaveOneOut} "
                + "{missingAlleles}{inbreeding}",
            results: "Of {testedCount} individuals, {excludedCount} had genotypes improbable for their stratum "
                + "(P < {threshold}), where {expectedCount} would be expected by chance.")
    }

    /// The sample, the simulations and the genotype model.
    ///
    /// - Parameter options: The simulations and seed.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        [
            "locusCount": AnalysisReport.count(locusCount),
            "leaveOneOut": leavesOneOut
                ? "Each individual was left out of its own stratum's allele frequencies."
                : "Each individual's own genotype was included in its stratum's allele frequencies.",
            "missingAlleles": model.missingAlleleSentence,
            "inbreeding": model.inbreedingSentence,
        ]
    }
}
