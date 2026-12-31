//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterDescription+Genetics.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension ParameterDescription {
    /// Some of the loci.
    static let loci = ParameterDescription("loci", "Only these loci.", .names(.loci), allowsSeveral: true,
                                           whenOmitted: .means("all loci"))
    /// How individuals are grouped.
    static let level = ParameterDescription("level", "The strata level that groups individuals, for data with regions "
                                            + "or other larger groups.", .names(.strataLevels),
                                            whenOmitted: .means("populations"))
}
