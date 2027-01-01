//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityArguments+Genetics.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension CapabilityArguments {

    /// The strata level asked for, or the populations'.
    ///
    /// - Parameter dataset: The genotypes, which must have strata.
    /// - Returns: The level's name.
    func level(in dataset: ImportedDataset) -> String {
        text("level") ?? StructureOptions(dataset: dataset, sample: .adults).defaultLevel ?? ""
    }
}
