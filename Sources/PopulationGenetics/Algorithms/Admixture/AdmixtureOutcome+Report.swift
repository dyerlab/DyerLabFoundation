//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureOutcome+Report.swift
//  PopulationGenetics
//
//  Results values for admixture proportions.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AdmixtureOutcome {

    /// The log-likelihood, the evidence for K and the mean ancestry.
    public var resultsValues: [String: String] {
        var evidence = ""
        if case .posterior(let alpha, let logEvidence, _) = fit {
            evidence = ", with ln P(D|K) estimated as \(AnalysisReport.number(logEvidence))"
                + (alpha.isFinite ? " and α as \(AnalysisReport.number(alpha))" : "")
        }
        return [
            "logLikelihood": AnalysisReport.number(logLikelihood),
            "evidence": evidence,
            "meanAncestry": meanAncestry.map(AnalysisReport.number).joined(separator: ", "),
        ]
    }
}
