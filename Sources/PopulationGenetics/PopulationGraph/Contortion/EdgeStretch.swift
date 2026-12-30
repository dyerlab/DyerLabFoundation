//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeStretch.swift
//  PopulationGenetics
//
//  Whether an edge's bootstrap interval places it on one side of the graph's typical edge.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// Whether an edge departs from its reference with confidence.
public enum EdgeStretch: String, Sendable, Codable, CaseIterable {

    /// The whole interval is above 0: the edge is genetically longer than its physical length implies.
    case compressed = "Compressed"

    /// The whole interval is below 0: the edge is genetically shorter than its physical length implies.
    case extended = "Extended"

    /// The interval spans 0.
    case neither = "Neither"
}
