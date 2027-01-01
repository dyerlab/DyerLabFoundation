//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierOutcome.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// The outcome of an ``OutlierAnalysis``.
public struct OutlierOutcome: AnalysisOutcome {
    /// The label this outcome was produced under.
    public let tag: AnalysisTag
    /// The loci tested, in the dataset's order.
    public let loci: [OutlierLocus]
    /// The methods used. One asked for is missing if there were too few loci for it.
    public let methods: [OutlierMethod]
    /// Fst over the loci tested, corrected for sample size, without those the island model calls outliers.
    public let neutralFst: Double
    /// The degrees of freedom of the chi-square that fits the loci, if there are enough of them.
    public let degreesOfFreedom: Double?
    /// The populations compared.
    public let populationCount: Int
    /// The range of Fst that holds 99% of neutral loci under the island model, at each tested locus's heterozygosity;
    /// empty if that method wasn't used.
    public let limits: [ClosedRange<Double>]
    /// What was decided or noticed while testing.
    public let notes: [AnalysisNote]

    /// `AnalysisType.outlierLoci`.
    public var analysisType: AnalysisType { .outlierLoci }
    /// ``neutralFst``.
    public var statistic: Double { neutralFst }
    /// The loci that at least one method calls outliers.
    public var candidates: [OutlierLocus] { loci.filter { !$0.calledBy.isEmpty } }
}
