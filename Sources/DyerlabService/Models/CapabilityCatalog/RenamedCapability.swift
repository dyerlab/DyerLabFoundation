//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RenamedCapability.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// A capability's earlier name, so that requests saved under it still run.
///
/// Models and menus are only told the current names.
public struct RenamedCapability: Hashable, Sendable {
    /// The earlier id.
    public var id: String
    /// The id that replaced it.
    public var current: String
    /// The options that changed names, from earlier to current.
    public var options: [String: String]
    /// What the earlier one did where the current one, left to its defaults, does something else.
    public var defaults: [String: ParameterValue]

    /// Creates a rename.
    ///
    /// - Parameters:
    ///   - id: The earlier id.
    ///   - current: The id that replaced it.
    ///   - options: The options that changed names, from earlier to current (default none).
    ///   - defaults: The earlier defaults that differ, by current name (default none).
    public init(_ id: String, to current: String, options: [String: String] = [:],
                defaults: [String: ParameterValue] = [:]) {
        self.id = id
        self.current = current
        self.options = options
        self.defaults = defaults
    }

    /// The names used before the genetic capabilities took those of gstudio's functions.
    public static let standard = [
        RenamedCapability("amova", to: "genetic_structure", options: ["statistic": "statistics"],
                          defaults: ["statistics": .list(["phi_st_gene_copies"])]),
        RenamedCapability("differentiation_by_locus", to: "genetic_structure", defaults: [
            "by": .text("locus"), "statistics": .list(["gst", "gst_prime", "dest"]),
        ]),
        RenamedCapability("genetic_distances", to: "genetic_distance"),
        RenamedCapability("isolation_by_distance", to: "genetic_isolation"),
    ]
}
