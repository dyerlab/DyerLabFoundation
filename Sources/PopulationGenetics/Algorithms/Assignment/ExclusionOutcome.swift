//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExclusionOutcome.swift
//  PopulationGenetics
//
//  The exclusion tests of every individual.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Every individual's exclusion test.
public struct ExclusionOutcome: AnalysisOutcome {

    /// The P below which ``statistic`` counts an individual as excluded.
    public static let threshold = 0.01

    /// One row per individual, in the data's order.
    public let individuals: [ExcludedIndividual]

    /// The residents simulated for each individual.
    public let simulations: Int

    /// `AnalysisType.exclusion`.
    public var analysisType: AnalysisType { .exclusion }

    /// `AnalysisType.exclusion`'s tag.
    public var tag: AnalysisTag { AnalysisType.exclusion.tag }

    /// How many individuals could be tested.
    public var testedCount: Int { individuals.count { $0.pValue != nil } }

    /// How many individuals fall below ``threshold``.
    public var statistic: Double { Double(excluded().count) }

    /// `nil`: each individual has its own P.
    public var pValue: Double? { nil }

    /// The individuals whose genotypes are improbable for their stratum.
    ///
    /// - Parameter threshold: The P to fall below (default ``threshold``).
    /// - Returns: Their rows, least probable first.
    public func excluded(below threshold: Double = threshold) -> [ExcludedIndividual] {
        individuals.filter { ($0.pValue ?? 1) < threshold }
            .sorted { ($0.pValue ?? 1, $0.ordinal) < ($1.pValue ?? 1, $1.ordinal) }
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - individuals: One row per individual.
    ///   - simulations: The residents simulated for each.
    public init(individuals: [ExcludedIndividual], simulations: Int) {
        self.individuals = individuals
        self.simulations = simulations
    }
}
