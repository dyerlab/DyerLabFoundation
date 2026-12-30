//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MatingRule.swift
//  PopulationGenetics
//
//  How the parents of simulated offspring are drawn.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// How parents are drawn in a ``PopulationSimulation``.
public enum MatingRule: String, Sendable, CaseIterable, Codable {

    /// Each offspring's mother is drawn at random, with replacement, and its father from the other adults, so family
    /// sizes vary as in the Wright–Fisher model and the effective size is about the census size.
    case wrightFisher = "wright_fisher"

    /// Every adult is a mother equally often, and a father as often, with mates shuffled. Family sizes don't vary, so
    /// the effective size is about twice the census size.
    case equalFamily = "equal_family"
}
