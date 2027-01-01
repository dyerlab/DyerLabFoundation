//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for the design-matched symmetric null.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension SymmetricNullAnalysis {

    /// Wording for the symmetric null.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "The directional statistics of the population graph were calibrated against {iterations} "
                + "data sets simulated under symmetric migration with the same design: {strataCount} strata of "
                + "{sampleSizes} individuals, {locusCount} loci and the observed missing genotypes. Allele "
                + "frequencies started at the pooled values and evolved for {generations} generations of migration "
                + "and drift (Ne = {effectiveSizes}), with {migration}. A population graph was estimated from each "
                + "data set, with a bandwidth multiplier of γ = {gamma}.",
            results: "ΔR² was {statistic}, against a {level}% cutoff of {cutoff} under symmetric migration "
                + "(one-sided {pValue}); the uncalibrated rule ΔR² > 0 would reject in {falsePositives}% of null data "
                + "sets. The source–sink scores' correlation with position was {sourceSink} (two-sided "
                + "{sourceSinkP}).")
    }

    /// The design and the simulation's settings.
    ///
    /// - Parameter options: The data sets simulated and seed.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        func range(_ values: [Int]) -> String {
            let low = values.min() ?? 0, high = values.max() ?? 0
            return low == high ? AnalysisReport.count(low)
                : "\(AnalysisReport.count(low))–\(AnalysisReport.count(high))"
        }
        return [
            "strataCount": AnalysisReport.count(strata.count),
            "sampleSizes": range(sampleSizes),
            "locusCount": AnalysisReport.count(loci.count),
            "generations": AnalysisReport.count(generations),
            "effectiveSizes": range(effectiveSizes),
            "migration": usesTunedKernel
                ? "a migration rate among strata, weighted towards near ones, tuned so that Gst matched "
                    + AnalysisReport.number(targetGst)
                : "a supplied migration matrix",
            "gamma": AnalysisReport.number(gamma),
        ]
    }
}

extension SymmetricNullOutcome {

    /// The statistics, the cutoff and what the uncalibrated rule would do.
    public var resultsValues: [String: String] {
        [
            "level": AnalysisReport.number(100 * level),
            "cutoff": AnalysisReport.number(cutoff),
            "falsePositives": AnalysisReport.number(100 * falsePositiveRate),
            "sourceSink": AnalysisReport.number(observed.sourceSinkCorrelation),
            "sourceSinkP": AnalysisReport.pValue(sourceSinkPValue),
        ]
    }
}
