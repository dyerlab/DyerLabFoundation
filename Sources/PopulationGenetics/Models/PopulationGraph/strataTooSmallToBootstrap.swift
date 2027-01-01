//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  strataTooSmallToBootstrap.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Graph
import Foundation

/// The strata too small to bootstrap, for telling the user why ``PermutePopgraph(data:groups:bootstraps:seed:)``
/// won't run.
///
/// - Parameter groups: The stratum of each individual.
/// - Returns: Each stratum with fewer than ``minimumBootstrapStratum`` individuals, by name, with its size.
public func strataTooSmallToBootstrap(_ groups: [String]) -> [(name: String, count: Int)] {
    Dictionary(grouping: groups) { $0 }
        .filter { $0.value.count < minimumBootstrapStratum }
        .map { (name: $0.key, count: $0.value.count) }
        .sorted { $0.name < $1.name }
}
