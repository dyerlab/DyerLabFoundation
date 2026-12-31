//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusDifferentiation.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// The differentiation at a biallelic locus, from one allele's frequency in each population.
///
/// Fst here is the variance of the allele's frequency among populations over p̄(1 − p̄). It isn't corrected for sample
/// size, unlike the usual estimators, whose correction gives some loci a negative value and spoils the shape of the
/// distribution. It is for comparing loci with each other, not for reporting how different the populations are.
struct LocusDifferentiation: Sendable {
    /// The number of populations.
    let populations: Int
    /// The expected heterozygosity of the populations taken as one, each with the same weight.
    let heterozygosity: Double
    /// Fst, not corrected for sample size.
    let fst: Double
    /// The variance among populations without that due to sampling, which estimates Fst · p(1 − p).
    let among: Double
    /// An estimate of p(1 − p) for the allele's frequency before the populations diverged.
    let total: Double

    /// Computes the differentiation.
    ///
    /// The mean of independent frequencies varies by S²/r, so p̄(1 − p̄) is too small by that much on average. Each
    /// population's own frequency varies by p(1 − p)/m in samples of m gene copies, which p̂(1 − p̂)/(m − 1) estimates
    /// without bias. Those two facts give `total` and `among`.
    ///
    /// - Parameters:
    ///   - copies: The allele's copies in each population's sample.
    ///   - sizes: The gene copies in each sample, all of them at least 2.
    /// - Returns: `nil` if there are fewer than two populations, or the locus doesn't vary.
    init?(copies: [Int], sizes: [Int]) {
        guard copies.count >= 2, copies.count == sizes.count else { return nil }
        let r = Double(copies.count)
        var sum = 0.0, squares = 0.0, sampling = 0.0
        for (count, size) in zip(copies, sizes) {
            let p = Double(count) / Double(size)
            sum += p
            squares += p * p
            sampling += p * (1 - p) / Double(size - 1)
        }
        let mean = sum / r
        guard mean > 1e-12, mean < 1 - 1e-12 else { return nil }
        let variance = max(0, squares - sum * sum / r) / (r - 1)
        populations = copies.count
        heterozygosity = 2 * mean * (1 - mean)
        fst = variance / (mean * (1 - mean))
        among = variance - sampling / r
        total = mean * (1 - mean) + variance / r
    }

    /// Fst over many loci, corrected for sample size: the ratio of the two sums.
    ///
    /// - Parameter loci: The loci.
    /// - Returns: The estimate, or `nil` with no loci.
    static func fst(over loci: some Sequence<LocusDifferentiation>) -> Double? {
        let sums = loci.reduce(into: (among: 0.0, total: 0.0)) { $0.among += $1.among; $0.total += $1.total }
        return sums.total > 0 ? sums.among / sums.total : nil
    }
}
