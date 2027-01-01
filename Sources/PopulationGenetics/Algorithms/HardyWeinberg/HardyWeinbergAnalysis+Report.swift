//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods keys: `locus`, `where` (" in <stratum>" or empty), `sampleSize`,
//  `alleleCount`, `genotypeCount` and `correction` (a sentence, or empty).
//
//  Created by Rodney Dyer on 2026.11.16.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension HardyWeinbergAnalysis {

    /// Hardy–Weinberg wording, for either method.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "Departure from Hardy–Weinberg proportions at {locus}{where} was tested in "
                + "{sampleSize} individuals carrying {alleleCount} alleles with {test}.",
            results: "Genotype counts at {locus}{where} {departure} Hardy–Weinberg proportions ("
                + "{estimate}{pValue}).")
    }

    /// The locus, the sample and the correction.
    ///
    /// - Parameter options: Unused; the test is analytic.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        [
            "locus": locus,
            "where": stratum.map { " in \($0)" } ?? "",
            "sampleSize": AnalysisReport.count(sampleSize),
            "alleleCount": AnalysisReport.count(alleleCount),
            "genotypeCount": AnalysisReport.count(counts.count),
            "test": testDescription(options: options),
        ]
    }

    /// The test, as the Methods name it.
    ///
    /// - Parameter options: The options the analysis runs with.
    /// - Returns: A noun phrase.
    private func testDescription(options: AnalysisOptions) -> String {
        switch method {
        case .exact where usesPermutations:
            "an exact test conditional on the allele counts, its P estimated from "
                + "\(AnalysisReport.count(options.iterations)) random permutations of the alleles among individuals "
                + "(Guo & Thompson 1992)"
        case .exact:
            "an exact test conditional on the allele counts (Wigginton et al. 2005)"
        case .chiSquare:
            "a chi-square goodness-of-fit test over all \(AnalysisReport.count(counts.count)) possible genotypes"
                + (isCorrected ? ", with a continuity correction because some genotypes were expected fewer than "
                    + "five times" : "")
        }
    }
}
