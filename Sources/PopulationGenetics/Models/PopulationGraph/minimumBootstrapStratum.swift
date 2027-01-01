//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  minimumBootstrapStratum.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Graph
import Foundation

/// The fewest individuals a stratum needs for ``PermutePopgraph(data:groups:bootstraps:seed:)``. Resampling fewer
/// with replacement often gives copies of one or two genotypes, and so no estimate of the variance within the stratum.
public let minimumBootstrapStratum = 4
