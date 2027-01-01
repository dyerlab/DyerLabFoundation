//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionInterval.swift
//  PopulationGenetics
//
//  One edge's contortion with its bootstrap interval.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// An edge's contortion and how well it is estimated.
public struct EdgeContortionInterval: Sendable, Hashable, Identifiable {

    /// The edge and its contortion.
    public let edge: EdgeContortion

    /// The percentile bootstrap interval; `nil` without a bootstrap, or if the edge could be measured in fewer than
    /// half the replicates (or fewer than 10).
    public let interval: ClosedRange<Double>?

    /// Which side of 0 the interval lies on; `nil` without an interval.
    public var stretch: EdgeStretch? {
        interval.map { $0.lowerBound > 0 ? .compressed : $0.upperBound < 0 ? .extended : .neither }
    }

    /// The edge's ends.
    public var id: [String] { [edge.from, edge.to] }
}
