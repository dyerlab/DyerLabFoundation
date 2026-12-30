//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for admixture proportions.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AdmixtureAnalysis {

    /// Wording for either method.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "The ancestry of {individualCount} individuals from K = {clusters} clusters was estimated from "
                + "{locusCount} loci under the admixture model of Pritchard et al. (2000), with unlinked loci and "
                + "independent allele frequencies, by {method}.",
            results: "The log-likelihood of the estimates was {logLikelihood}{evidence}. Mean ancestry from the "
                + "clusters was {meanAncestry}.")
    }

    /// The sample, K and the method's settings.
    ///
    /// - Parameter options: The seed.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        let description = switch method {
        case .expectationMaximization(let starts, _, _):
            "maximum likelihood, keeping the best of \(AnalysisReport.count(starts)) "
                + "expectation–maximization runs from random starting points (Tang et al. 2005)"
        case .gibbs(let burnIn, let iterations, let alpha, _, let updatesAlpha):
            "Gibbs sampling, with posterior means over \(AnalysisReport.count(iterations)) iterations after a "
                + "burn-in of \(AnalysisReport.count(burnIn)) and the Dirichlet parameter α "
                + (updatesAlpha ? "estimated from the data" : "fixed at \(AnalysisReport.number(alpha))")
        }
        return [
            "individualCount": AnalysisReport.count(individualCount),
            "locusCount": AnalysisReport.count(locusCount),
            "clusters": AnalysisReport.count(clusters),
            "method": description,
        ]
    }
}
