//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CongruenceTest.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The result of ``TestCongruence(_:_:)``.
public struct CongruenceTest: Sendable, Equatable {
    /// Pearson correlation between the two graphs' pairwise shortest-path
    /// distances, over node pairs finite in both.
    public let correlation: Double
    /// The t statistic `r · √(df / (1 − r²))`.
    public let statistic: Double
    /// Degrees of freedom: (number of usable pairs) − 2.
    public let df: Int
    /// Two-sided p-value, matching R's `cor.test(method = "pearson")`.
    public let pValue: Double
    /// The number of node pairs used (those finite in both distance matrices).
    public let n: Int
}
