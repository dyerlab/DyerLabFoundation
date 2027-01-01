//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  UnitDistanceMatrix.swift
//  PopulationGenetics
//
//  The matrix a `DistanceResult` holds: any measure among named units. The
//  measure itself is in the result's `DistanceSpec`.
//
//  Created by Rodney Dyer on 2026.11.08.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// A symmetric matrix of pairwise distances among named individuals or strata.
public typealias UnitDistanceMatrix = DistanceMatrix<UnitDistanceKind>
