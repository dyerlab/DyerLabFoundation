//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierAnalysis+Report.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

extension OutlierAnalysis {

    /// The wording for either method or both.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "Loci whose differentiation stands out were sought among {lociTested} biallelic loci in "
                + "{populations} populations. {limits} {methods} The false discovery rate was held at {threshold} "
                + "(Benjamini & Hochberg 1995).",
            results: "{found} Fst over the remaining loci was {statistic}.")
    }

    /// The sizes, the methods and the rate.
    ///
    /// - Parameter options: The options the analysis runs with.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        let sentences = methods.filter { samples.count >= $0.fewestLoci }.map { method in
            switch method {
            case .chiSquare:
                "A chi-square distribution was fitted by maximum likelihood to Fst, not corrected for sample size, "
                    + "without the highest and lowest \(Int(Self.trim * 100))% of loci, and each locus was compared "
                    + "with its upper tail (Whitlock & Lotterhos 2015)."
            case .islandModel:
                "Each locus was compared with neutral loci of similar heterozygosity, from "
                    + "\(AnalysisReport.count(options.iterations)) simulated at the equilibrium of Wright’s island "
                    + "model with the same Fst and sample sizes (after Beaumont & Nichols 1996)."
            }
        }
        return ["lociTested": AnalysisReport.count(samples.count), "populations": AnalysisReport.count(populationCount),
                "limits": "A locus was used if at least "
                    + "\(AnalysisReport.count(Int((shareOfPopulations * 100).rounded())))% of the populations had "
                    + "\(fewestAdults) or more adults genotyped and its expected heterozygosity was at least "
                    + "\(leastHeterozygosity.formatted()).",
                "methods": sentences.joined(separator: " "), "threshold": threshold.formatted()]
    }
}

extension OutlierOutcome {

    /// What was `found`, in a sentence for each method.
    public var resultsValues: [String: String] {
        var found = methods.map { method in
            let called = loci.compactMap { $0.findings[method] }.filter(\.isOutlier)
            let low = called.count { $0.direction == .low }
            let count = called.isEmpty ? "no loci"
                : called.count == 1 ? "1 locus" : "\(AnalysisReport.count(called.count)) loci"
            return "The \(method == .chiSquare ? "chi-square" : "island model") method suggests \(count)"
                + (low > 0 ? ", \(low) of them for low Fst." : ".")
        }
        if methods.count > 1, !candidates.isEmpty {
            found.append("\(candidates.count { $0.calledBy.count > 1 }) of them are suggested by both.")
        }
        return ["found": found.joined(separator: " ")]
    }
}
