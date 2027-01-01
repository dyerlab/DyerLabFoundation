//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergOutcome.swift
//  PopulationGenetics
//
//  The result of a `HardyWeinbergAnalysis`: one row of gstudio's hwe.test()
//  table (Stratum, Locus, statistic, df, p.value, method).
//
//  Created by Rodney Dyer on 2026.11.16.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// The test of Hardy–Weinberg proportions at one locus.
public struct HardyWeinbergOutcome: AnalysisOutcome {

    /// The locus's name.
    public let locus: String

    /// The stratum tested, or `nil` for the individuals as a whole.
    public let stratum: String?

    /// The chi-square statistic, Σ max(|O − E| − c, 0)² / E with c = ½ when ``isCorrected``; `.nan` for an exact
    /// test, which has none.
    public let statistic: Double

    /// The degrees of freedom, ℓ(ℓ − 1)/2 for ℓ alleles; `nil` for an exact test.
    public let degreesOfFreedom: Int?

    /// The P: exact, estimated from ``permutations``, or the upper tail of the chi-square.
    public let pValue: Double?

    /// Whether the continuity correction was applied.
    public let isCorrected: Bool

    /// The individuals genotyped.
    public let sampleSize: Int

    /// The observed and expected count of every genotype.
    public let counts: [GenotypeCount]

    /// How the test was made.
    public let testMethod: HardyWeinbergMethod

    /// The permutations behind an exact test of three or more alleles; `nil` for any other test.
    public let permutations: Int?

    /// Always `AnalysisType.hardyWeinberg`.
    public var analysisType: AnalysisType { .hardyWeinberg }

    /// `AnalysisType.hardyWeinberg`'s tag.
    public var tag: AnalysisTag { AnalysisType.hardyWeinberg.tag }

    /// The method, as gstudio's `method` column gives it.
    public var method: String {
        switch testMethod {
        case .chiSquare:
            "Chi-square test for Hardy-Weinberg equilibrium" + (isCorrected ? " with continuity correction" : "")
        case .exact:
            "Exact test for Hardy-Weinberg equilibrium"
                + (permutations.map { " (Monte Carlo p-value, \($0) permutations)" } ?? "")
        }
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - locus: The locus's name.
    ///   - stratum: The stratum, or `nil`.
    ///   - statistic: The chi-square statistic, or `.nan`.
    ///   - degreesOfFreedom: Its degrees of freedom, or `nil`.
    ///   - pValue: The P.
    ///   - isCorrected: Whether the continuity correction was applied.
    ///   - sampleSize: The individuals genotyped.
    ///   - counts: The genotype counts.
    ///   - testMethod: How the test was made.
    ///   - permutations: The permutations used, or `nil`.
    public init(locus: String, stratum: String?, statistic: Double, degreesOfFreedom: Int?, pValue: Double?,
                isCorrected: Bool, sampleSize: Int, counts: [GenotypeCount],
                testMethod: HardyWeinbergMethod, permutations: Int? = nil) {
        self.locus = locus
        self.stratum = stratum
        self.statistic = statistic
        self.degreesOfFreedom = degreesOfFreedom
        self.pValue = pValue
        self.isCorrected = isCorrected
        self.sampleSize = sampleSize
        self.counts = counts
        self.testMethod = testMethod
        self.permutations = permutations
    }
}
