//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisTag+PopulationGenetics.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AnalysisTag {
    /// This package's label for `AMOVA.permutationTest` — a multi-locus
    /// distance-based variance decomposition. See `AMOVAResult.phi`.
    public static let amovaPhiST = AnalysisTag("amovaPhiST")

    /// This package's label for Weir & Cockerham's θ (``WeirCockerhamAnalysis``):
    /// the among-strata share of a nested analysis of variance of allele
    /// indicators, with individuals within strata and alleles within individuals.
    public static let weirCockerhamTheta = AnalysisTag("weirCockerhamTheta")

    /// This package's label for a by-locus structure table: θ, Φ_ST, Gst, G′st and Dest at each locus, with
    /// multilocus ratios of sums (`StructureAnalysis`).
    public static let differentiationByLocus = AnalysisTag("differentiationByLocus")

    /// This package's label for 2Gener's Φ_FT — AMOVA among the paternal
    /// gametes of different mothers (Smouse et al. 2001).
    public static let twoGenerPhiFT = AnalysisTag("twoGenerPhiFT")

    /// This package's label for rarefaction at a specific diversity metric.
    /// Unlike `.amovaPhiST`, this encodes real data (`type`) into the tag's
    /// `rawValue` — different diversity metrics need distinguishable tags,
    /// so a single constant wouldn't do.
    ///
    /// - Parameter type: The diversity metric being rarefied.
    /// - Returns: A tag such as `rarefaction.A`.
    public static func rarefaction(_ type: DiversityType) -> AnalysisTag {
        AnalysisTag("rarefaction.\(type)")
    }
}
