//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Capabilities.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension ImportedDataset {

    /// The adults of the populations with at least some number of them, and each one's population.
    ///
    /// - Parameters:
    ///   - minimum: The fewest adults (default 1).
    ///   - level: The strata level, or `nil` (the default) for the populations.
    /// - Returns: The adults' rows and populations, and the populations left out.
    func adultsByStratum(atLeast minimum: Int = 1, level: String? = nil)
        -> (rows: [Int], names: [String], omitted: [String]) {
        let named = adultOrdinals.map { ($0, PopulationGraphBuilder.name(at: $0, level: level, in: self)) }
            .filter { !$0.1.isEmpty }
        let counts = named.reduce(into: [String: Int]()) { $0[$1.1, default: 0] += 1 }
        let kept = named.filter { counts[$0.1]! >= minimum }
        return (kept.map(\.0), kept.map(\.1), counts.filter { $0.value < minimum }.keys.sorted())
    }

    /// The positions of some loci.
    ///
    /// - Parameter names: Their names, or `nil` for every locus.
    /// - Returns: The positions, in the dataset's order.
    func locusIndices(_ names: [String]?) -> [Int] {
        guard let names else { return Array(matrix.loci.indices) }
        return matrix.loci.indices.filter { names.contains(matrix.loci[$0].name) }
    }
}
