//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusSubsampleDraw.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Graph
import Foundation

/// One locus subset from ``LocusSubsampleNull(genotypes:groups:lociPerSubset:subsets:gamma:seed:)``
/// — mirrors a row of gstudio's `locus_subsample_null()` table.
public struct LocusSubsampleDraw: Sendable, Equatable {
    /// Number of loci in the subset (`k`).
    public let k: Int
    /// Replicate number within this `k` (1-based, `subset`).
    public let subset: Int
    /// The loci drawn, in draw order.
    public let loci: [String]
    /// Loci in the subset polymorphic in the stratum-averaged frequencies
    /// (`n_poly_global`).
    public let polymorphicGlobal: Int
    /// Mean number of subset loci polymorphic within a stratum (`n_poly_pop`).
    public let polymorphicPerPopulation: Double
    /// Mean within-stratum expected heterozygosity `1 − Σp²` over strata × loci (`He`).
    public let expectedHeterozygosity: Double
    /// Edges in the rebuilt Population Graph (`n_edges`); `nil` if it could not be built.
    public let edgeCount: Int?
    /// Mean `|Δ|` over its edges at `gamma` (`mean_abs_delta`); `nil` if the
    /// graph could not be built, `.nan` if it has no edges.
    public let meanAbsDelta: Double?
    /// Whether the graph was built (`ok`).
    public var succeeded: Bool { edgeCount != nil }
}
