//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PermutationNull.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// A permutation test, running or finished: the observed statistic and the permuted ones, for showing the null
/// distribution and P.
public struct PermutationNull: Sendable, Equatable {
    /// The observed statistic.
    public let observed: Double
    /// The statistic's symbol, such as `Φ_ST`.
    public let statisticLabel: String
    /// The permutations it draws in all.
    public let total: Int
    /// The permuted statistics so far, in the order drawn.
    public var values: [Double]

    /// Creates a test.
    ///
    /// - Parameters:
    ///   - observed: The observed statistic.
    ///   - statisticLabel: The statistic's symbol.
    ///   - total: The permutations it will draw.
    ///   - values: The permuted statistics so far (default none).
    public init(observed: Double, statisticLabel: String, total: Int, values: [Double] = []) {
        self.observed = observed
        self.statisticLabel = statisticLabel
        self.total = total
        self.values = values
    }

    /// The permuted statistics at least as large as the observed one.
    public var extremeCount: Int { values.count { $0 >= observed } }

    /// The test in a sentence, for whoever can't see the plot.
    public var summary: String {
        guard !values.isEmpty else { return "No permutations." }
        let number = AnalysisReport.number, mean = values.reduce(0, +) / Double(values.count)
        return "\(statisticLabel) of \(values.count.formatted()) permutations, from \(number(values.min() ?? .nan)) to "
            + "\(number(values.max() ?? .nan)) with a mean of \(number(mean)). \(extremeCount.formatted()) of them reach "
            + "the observed \(number(observed))."
    }
}
