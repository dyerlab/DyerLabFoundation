//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GreatCircleKind.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Marks a `DistanceMatrix` as holding pairwise great-circle distances. See
/// `pairwiseGreatCircleDistance`.
public enum GreatCircleKind: PairwiseMeasure {
    /// The column name used for great-circle distance in combined exports.
    public static let columnName = "GreatCircleDistance"
}
