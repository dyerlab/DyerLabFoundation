//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SpatialMatrix.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.07.13.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Matrix
import PresentationZen

/// A symmetric matrix of pairwise great-circle distances (km) among named locations.
public typealias SpatialMatrix = DistanceMatrix<GreatCircleKind>
