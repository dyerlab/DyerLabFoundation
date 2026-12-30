//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MigrationModel.swift
//  PopulationGenetics
//
//  What moves between simulated populations.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// What a migration matrix moves in a ``PopulationSimulation``.
public enum MigrationModel: String, Sendable, CaseIterable, Codable {

    /// Adults move before mating. A small population can lose every adult and go extinct.
    case individual

    /// No adult moves: each offspring draws the population both its parents come from, in proportion to the adults
    /// each population would have sent. Populations never go extinct.
    case parental
}
