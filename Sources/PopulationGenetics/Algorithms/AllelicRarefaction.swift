//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AllelicRarefaction.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Performs allelic rarefaction by resampling alleles without replacement.
///
/// This function:
/// 1. Extracts all alleles from the genotypes (2N alleles from N diploid genotypes)
/// 2. Repeatedly samples a subset of alleles (2 × size alleles)
/// 3. Computes the diversity metric for each subsample, and for the full
///    allele pool (the observed value) — the same statistic both times,
///    confirmed equivalent to `GenotypeFrequencies.A`/`.A95`/`.Ae` computed
///    directly from `genotypes`, since both share the same non-empty-allele
///    filtering convention (`Genotype.ploidy` never leaves an empty allele
///    in a `.Diploid` genotype, and `.Haploid` always picks the non-empty one)
/// 4. Returns the distribution of rarefied diversity values
///
/// Supported metrics:
/// - **A**: Allelic richness (number of unique alleles)
/// - **A95**: Number of common alleles (frequency ≥ 5%)
/// - **Ae**: Effective number of alleles (1/Σp²)
///
/// - Parameters:
///   - genotypes: The array of genotypes to analyze.
///   - type: The allelic diversity metric to compute (A, A95, or Ae).
///   - size: The target subsample size in genotypes (will sample 2×size alleles).
///   - iterations: Number of resampling iterations (defaults to 999).
///   - seed: PRNG seed, for reproducibility.
/// - Returns: A `NullDistributionResult` with observed and rarefied diversity
///   values. If `size`/`genotypes` don't leave enough real (non-missing)
///   alleles to draw from, `observed` is `.nan` and `values` is empty rather
///   than throwing — check `values.isEmpty` before use.
public func AllelicRarefaction(genotypes: [Genotype],
                               type: DiversityType,
                               size: Int,
                               iterations: Int = 999,
                               seed: UInt64) -> NullDistributionResult {
    let N = genotypes.count

    // Only non-missing alleles are eligible for resampling — a genotype with an
    // empty-string allele (haploid or fully missing) contributes 0 or 1 allele,
    // never a literal "" allele, matching `GenotypeFrequencies.addGenotype`'s
    // treatment of the same placeholder. `leftAllele`/`rightAllele` are
    // non-optional `String`, so `compactMap` here would silently do nothing —
    // an explicit `filter` is required.
    var alleles = genotypes.map { $0.leftAllele }.filter { !$0.isEmpty }
    alleles.append(contentsOf: genotypes.map { $0.rightAllele }.filter { !$0.isEmpty })

    // `size >= N * 2` catches the common diploid-complete case cheaply; the
    // `alleles.count` check additionally guards against missing/haploid
    // genotypes shrinking the pool below `2 * size` alleles, which would
    // otherwise crash the slice below. This guard has no genotypic
    // equivalent, so it stays here rather than inside the shared engine.
    guard size < N * 2, 2 * size <= alleles.count else {
        return NullDistributionResult(analysisType: .rarefaction(type), observed: .nan, values: [], size: size)
    }

    func statistic(_ samp: [String]) -> Double {
        if type == .A {
            return Double(Set<String>(samp).count)
        } else {
            let hist = samp.valueCounts()
            var ctr = 0.0

            for (_, v) in hist {
                let f = v / Double(samp.count)

                if type == .A95 && f >= 0.05 {
                    ctr += 1.0
                }
                else if type == .Ae {
                    ctr += (f * f)
                }
            }

            if type == .A95 {
                return ctr
            } else if type == .Ae && ctr > 0.0 {
                return 1.0 / ctr
            } else {
                return Double.nan
            }
        }
    }

    // `size` here is the number of *genotypes*; the engine draws exactly the
    // element count it's given from `population`, so the caller (this
    // function) is responsible for the ×2 allele-vs-genotype scaling —
    // matching every other unit the engine doesn't know about.
    return Resampling.subsampleTest(
        population: alleles, size: 2 * size, iterations: iterations, seed: seed, tag: .rarefaction(type)
    ) { sample in
        statistic(sample)
    }
}
