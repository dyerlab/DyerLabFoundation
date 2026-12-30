//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeProbability+Report.swift
//  PopulationGenetics
//
//  Sentences describing the genotype model, shared by the assignment and exclusion reports.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension GenotypeProbability {

    /// What was done about alleles a stratum lacks.
    var missingAlleleSentence: String {
        minimumFrequency > 0
            ? "An allele missing from a stratum was given a frequency of \(AnalysisReport.number(minimumFrequency))."
            : "A stratum lacking one of an individual's alleles was excluded as its origin."
    }

    /// The inbreeding coefficient, with a leading space, or nothing when it is 0.
    var inbreedingSentence: String {
        inbreeding > 0
            ? " Genotype probabilities allowed for inbreeding (F = \(AnalysisReport.number(inbreeding)))." : ""
    }
}
