//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierLocus.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A locus tested for standing out from the rest in differentiation.
public struct OutlierLocus: Sendable, Hashable {

    /// Which way a locus stands out.
    public enum Direction: String, Sendable, Hashable {
        /// More differentiated than the rest, as local adaptation would make it.
        case high
        /// Less differentiated than the rest, as balancing selection would make it.
        case low
    }

    /// What one method says about a locus.
    public struct Finding: Sendable, Hashable {
        /// The probability of an Fst this extreme at a neutral locus.
        public let pValue: Double
        /// The false discovery rate at which the locus would be called an outlier.
        public let qValue: Double
        /// Which tail it is in.
        public let direction: Direction
        /// Whether `qValue` is within the rate asked for.
        public let isOutlier: Bool
    }

    /// The locus's place in the dataset.
    public let index: Int
    /// Its name.
    public let name: String
    /// The populations it was compared among.
    public let populations: Int
    /// The expected heterozygosity of the populations taken as one.
    public let heterozygosity: Double
    /// Fst, not corrected for sample size.
    public let fst: Double
    /// What each method that was used says.
    public let findings: [OutlierMethod: Finding]

    /// The methods that call it an outlier.
    public var calledBy: [OutlierMethod] { OutlierMethod.allCases.filter { findings[$0]?.isOutlier == true } }
}
