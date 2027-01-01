//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Rarefaction.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2025.06.05.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Performs rarefaction analysis on a collection of genotypes.
///
/// Rarefaction estimates genetic diversity at reduced sample sizes by repeatedly
/// resampling without replacement. This allows for fair comparison of diversity
/// between populations with different sample sizes.
///
/// Dispatches to `AllelicRarefaction` for allele-pool-based metrics (`.A`,
/// `.A95`, `.Ae`) and `GenotypicRarefaction` for the rest. `.A`/`.A95`/`.Ae`
/// also have an individual-based variant (preserves each individual's own
/// allele pairing rather than pooling alleles) — call `GenotypicRarefaction`
/// directly for that; this convenience wrapper always uses the allele-pool
/// version for those three, matching the historical/default behavior.
///
/// - Parameters:
///   - genotypes: The array of genotypes to analyze.
///   - type: The diversity metric to compute (e.g., A, Ae, A95).
///   - size: The target subsample size (must be smaller than the full sample).
///   - iterations: Number of resampling iterations (defaults to 999).
///   - seed: PRNG seed, for reproducibility.
/// - Returns: A `NullDistributionResult` (observed diversity at full sample
///   size vs. the distribution of rarefied estimates), or `nil` if invalid parameters.
public func Rarefaction(genotypes: [Genotype],
                        type: DiversityType,
                        size: Int,
                        iterations: Int = 999,
                        seed: UInt64) -> NullDistributionResult? {

    guard type != .Undefined else { return nil }

    if genotypes.isEmpty || size >= genotypes.count || iterations < 2 || size < 10 {
        return nil
    }

    if type.level == .Allelic {
        return AllelicRarefaction(genotypes: genotypes, type: type, size: size, iterations: iterations, seed: seed)
    } else {
        return GenotypicRarefaction(genotypes: genotypes, type: type, size: size, iterations: iterations, seed: seed)
    }
}
