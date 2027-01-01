//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypicRarefaction.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Performs individual-based rarefaction by resampling whole genotypes (not
/// decomposed alleles) without replacement — each sampled individual
/// contributes both of its alleles together, preserving the pairing that
/// `AllelicRarefaction`'s allele-pool approach discards. This is the
/// "individual-based" vs. "gene-based" rarefaction distinction discussed in
/// the literature (e.g. Kalinowski 2004): the two can give different results
/// for the same data, and neither is universally "more correct" — which one
/// matches how you actually want to model resampling is a real choice.
///
/// Supports two kinds of metric, both computed via `GenotypeFrequencies` on
/// each subsample:
/// - **Allelic** (`.A`, `.A95`, `.Ae`): the individual-based counterpart to
///   what `AllelicRarefaction` computes from an allele pool.
/// - **Genotypic** (`.Ho`, `.He`): single-population heterozygosity
///   statistics that only make sense computed from whole genotypes to begin
///   with — there's no allele-pool equivalent for these.
///
/// `.Ht`, `.Hi`, `.Hos`, `.Hes`, `.Pe`, and `.Undefined` are not supported
/// and return `nil`. The `.Ht`/`.Hi`/`.Hos`/`.Hes`/`.Pe` group are Nei-style
/// *hierarchical* measures (total vs. within-population heterozygosity,
/// etc.) that require explicit population/stratum partitioning this
/// function's flat `[Genotype]` signature has no way to express — silently
/// computing something for them would mean guessing at population structure
/// the caller never provided.
///
/// - Parameters:
///   - genotypes: The array of genotypes to analyze.
///   - type: The diversity metric to compute (`.A`, `.A95`, `.Ae`, `.Ho`, or `.He`).
///   - size: The target subsample size in genotypes.
///   - iterations: Number of resampling iterations (defaults to 999).
///   - seed: PRNG seed, for reproducibility.
/// - Returns: A `NullDistributionResult`, or `nil` if `type` is unsupported,
///   or `size`/`genotypes` are invalid.
public func GenotypicRarefaction(genotypes: [Genotype],
                                 type: DiversityType,
                                 size: Int,
                                 iterations: Int = 999,
                                 seed: UInt64) -> NullDistributionResult? {
    guard type == .A || type == .A95 || type == .Ae || type == .Ho || type == .He else { return nil }
    guard !genotypes.isEmpty, size > 0, size < genotypes.count else { return nil }

    func value(_ freq: GenotypeFrequencies) -> Double {
        switch type {
        case .A: return freq.A
        case .A95: return freq.A95
        case .Ae: return freq.Ae
        case .Ho: return freq.Ho
        default: return freq.He
        }
    }

    return Resampling.subsampleTest(
        population: genotypes, size: size, iterations: iterations, seed: seed, tag: .rarefaction(type)
    ) { sample in
        value(GenotypeFrequencies(genotypes: sample))
    }
}
