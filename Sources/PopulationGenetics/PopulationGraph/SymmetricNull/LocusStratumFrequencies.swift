//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusStratumFrequencies.swift
//  PopulationGenetics
//
//  Allele frequencies and sample sizes by stratum at one locus, with the differentiation and diversity the
//  symmetric null is matched on (gstudio's .pgn_freqs(), .pgn_gst() and .pgn_site_hs()).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A locus's allele frequencies in every stratum, with the individuals behind them.
struct LocusStratumFrequencies: Sendable {

    /// Frequencies by stratum, then allele; empty where a stratum has no genotypes.
    let frequencies: [[Double]]

    /// The individuals genotyped in each stratum.
    let sizes: [Int]

    /// Σp² in each stratum, `.nan` where it has no genotypes.
    private var homozygosities: [Double] {
        frequencies.map { p in p.isEmpty ? .nan : p.reduce(0) { $0 + $1 * $1 } }
    }

    /// Each stratum's unbiased expected heterozygosity, `.nan` where it has no genotypes.
    var expectedHeterozygosity: [Double] {
        zip(sizes, homozygosities).map { n, homozygosity in
            2 * Double(n) / Double(max(2 * n - 1, 1)) * (1 - homozygosity)
        }
    }

    /// Multilocus Gst (Nei & Chesser 1983), as the ratio of sums over loci, and the mean Hs.
    ///
    /// - Parameter loci: The loci.
    /// - Returns: Gst, `.nan` if every locus is fixed for one allele, and the mean Hs.
    static func differentiation(_ loci: [LocusStratumFrequencies]) -> (gst: Double, hs: Double) {
        var hsSum = 0.0, htSum = 0.0
        for locus in loci {
            let used = locus.sizes.indices.filter { locus.sizes[$0] > 1 }
            let K = Double(used.count)
            let harmonic = K / used.reduce(0) { $0 + 1 / Double(locus.sizes[$1]) }
            let he = locus.expectedHeterozygosity
            let hs = used.reduce(0) { $0 + he[$1] } / K
            let alleles = used.first.map { locus.frequencies[$0].count } ?? 0
            let homozygosity = (0..<alleles).reduce(0.0) { sum, a in
                let mean = used.reduce(0) { $0 + locus.frequencies[$1][a] } / K
                return sum + mean * mean
            }
            hsSum += hs
            htSum += 1 - homozygosity + hs / (2 * harmonic * K)
        }
        return ((htSum - hsSum) / htSum, hsSum / Double(loci.count))
    }

    /// Each stratum's Hs averaged over the loci at which it is genotyped.
    ///
    /// - Parameter loci: The loci.
    /// - Returns: One value per stratum.
    static func meanDiversity(_ loci: [LocusStratumFrequencies]) -> [Double] {
        let values = loci.map(\.expectedHeterozygosity)
        return (loci.first?.sizes ?? []).indices.map { k in values.map { $0[k] }.finiteMean }
    }
}

extension [Double] {

    /// The mean of the values that aren't `.nan`, or `.nan` if there are none.
    var finiteMean: Double {
        let kept = filter { !$0.isNaN }
        return kept.isEmpty ? .nan : kept.reduce(0, +) / Double(kept.count)
    }
}
