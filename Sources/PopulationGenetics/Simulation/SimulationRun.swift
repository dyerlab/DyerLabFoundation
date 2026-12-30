//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SimulationRun.swift
//  PopulationGenetics
//
//  The end of a forward simulation, and what happened on the way.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// What a ``PopulationSimulation`` produced.
public struct SimulationRun: Sendable {

    /// A population that lost its last adult.
    public struct Extinction: Sendable, Hashable {

        /// The population.
        public let stratum: String

        /// The generation in which it had no adults.
        public let generation: Int
    }

    /// The last generation.
    public let pool: GenotypePool

    /// The number of generations simulated; fewer than asked for if a census stopped the run.
    public let generations: Int

    /// The populations lost, in order.
    public let extinctions: [Extinction]
}
