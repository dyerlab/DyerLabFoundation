//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PhiSTKind.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Marks a `DistanceMatrix` as holding pairwise Φ_ST estimates. See `PairwisePhiST`.
public enum PhiSTKind: PairwiseMeasure {
    /// The column name used for Φ_ST in combined exports.
    public static let columnName = "PhiST"
}
