//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullOutcome.swift
//  PopulationGenetics
//
//  The observed directional statistics against their design-matched null.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// A population graph's directional statistics against symmetric migration.
public struct SymmetricNullOutcome: AnalysisOutcome {

    /// The observed graph's statistics.
    public let observed: DirectionalGraphStatistics

    /// The simulated data sets.
    public let replicates: [SymmetricNullReplicate]

    /// Each stratum's observed and simulated diversity.
    public let strata: [SymmetricNullStratum]

    /// The migration behind the null.
    public let tuning: SymmetricNullTuning

    /// The size of the test that ``cutoff`` gives.
    public let level: Double

    /// `AnalysisType.symmetricNull`.
    public var analysisType: AnalysisType { .symmetricNull }

    /// `AnalysisType.symmetricNull`'s tag.
    public var tag: AnalysisTag { AnalysisType.symmetricNull.tag }

    /// The observed ΔR².
    public var statistic: Double { observed.deltaR2 }

    /// The null distribution of ΔR².
    public var distribution: NullDistributionResult? {
        NullDistributionResult(analysisType: tag, observed: observed.deltaR2, values: null(\.deltaR2))
    }

    /// The one-sided P of ΔR²: the share of null graphs with one as large, counting the observed graph.
    public var pValue: Double? {
        let values = null(\.deltaR2)
        return observed.deltaR2.isNaN || values.isEmpty ? nil
            : Double(1 + values.count { $0 >= observed.deltaR2 }) / Double(1 + values.count)
    }

    /// The two-sided P of the source–sink correlation.
    public var sourceSinkPValue: Double? {
        let values = null(\.sourceSinkCorrelation), r = abs(observed.sourceSinkCorrelation)
        return r.isNaN || values.isEmpty ? nil
            : Double(1 + values.count { abs($0) >= r - 1e-12 }) / Double(1 + values.count)
    }

    /// The ΔR² to exceed at ``level``: that quantile of the null, or 0 if it is negative.
    public var cutoff: Double { Self.cutoff(null(\.deltaR2), level: level) ?? .nan }

    /// The same cutoff from connected null graphs only, or `nil` if there are none.
    public var connectedCutoff: Double? {
        Self.cutoff(replicates.compactMap(\.statistics).filter { $0.components == 1 }.map(\.deltaR2)
            .filter { !$0.isNaN }, level: level)
    }

    /// The false-positive rate of the uncalibrated rule, ΔR² > 0.
    public var falsePositiveRate: Double {
        let values = null(\.deltaR2)
        return Double(values.count { $0 > 0 }) / Double(values.count)
    }

    /// The share of null graphs with more than one component.
    public var fragmentedShare: Double {
        let graphs = replicates.compactMap(\.statistics)
        return Double(graphs.count { $0.components > 1 }) / Double(graphs.count)
    }

    /// Warns when the null's differentiation misses its target.
    public var notes: [AnalysisNote] {
        guard abs(tuning.simulatedGst - tuning.targetGst) > 0.2 * tuning.targetGst else { return [] }
        return [AnalysisNote(.warning,
                             "The null's Gst (\(AnalysisReport.number(tuning.simulatedGst))) differs from its "
                             + "target (\(AnalysisReport.number(tuning.targetGst))) by more than 20%; adjust the "
                             + "effective sizes, generations or kernel.")]
    }

    /// The null values of a statistic, leaving out graphs without it.
    ///
    /// - Parameter statistic: The statistic.
    /// - Returns: Its values, in simulation order.
    public func null(_ statistic: KeyPath<DirectionalGraphStatistics, Double>) -> [Double] {
        replicates.compactMap { $0.statistics?[keyPath: statistic] }.filter { !$0.isNaN }
    }

    /// Where the observed value of a statistic lies in its null.
    ///
    /// An observed graph far in the upper tail of ``DirectionalGraphStatistics/degreeShare``,
    /// ``DirectionalGraphStatistics/degreeScoreCorrelation`` or ``DirectionalGraphStatistics/degreeVariance`` is more
    /// hub-like than symmetric exchange produces for this design, so its source–sink scores largely restate which
    /// strata are hubs.
    ///
    /// - Parameter statistic: The statistic.
    /// - Returns: The share of null graphs at or below the observed value, or `nil` if either is missing.
    public func percentile(of statistic: KeyPath<DirectionalGraphStatistics, Double>) -> Double? {
        let values = null(statistic), value = observed[keyPath: statistic]
        return value.isNaN || values.isEmpty ? nil
            : Double(values.count { $0 <= value + 1e-12 }) / Double(values.count)
    }

    /// The upper quantile of null values, at least 0.
    private static func cutoff(_ values: [Double], level: Double) -> Double? {
        values.isEmpty ? nil : max(0, empiricalQuantile(values, probability: 1 - level))
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - observed: The observed graph's statistics.
    ///   - replicates: The simulated data sets.
    ///   - strata: Each stratum's diversity.
    ///   - tuning: The migration behind the null.
    ///   - level: The size of the cutoff.
    public init(observed: DirectionalGraphStatistics, replicates: [SymmetricNullReplicate],
                strata: [SymmetricNullStratum], tuning: SymmetricNullTuning, level: Double) {
        self.observed = observed
        self.replicates = replicates
        self.strata = strata
        self.tuning = tuning
        self.level = level
    }
}
