//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StructureShares.swift
//  PopulationGenetics
//
//  The among-strata share of the variance under one labelling after another,
//  for a permutation test. Only the statistic tested is computed. When every
//  unit is genotyped everywhere, the sizes of the strata are the same at each
//  locus, so the loci can be added up once into a matrix of how many alleles
//  each pair of units shares; it stands in for their squared distances, and a
//  permutation only adds up pairs within strata. With a genotype missing the
//  sizes differ among loci and permutations, and the alleles are counted again.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Φ_ST or θ under any labelling of the units, computed fast enough to permute.
///
/// Counting again gives exactly the values of ``StructureLoci/components(partition:workspace:)``. The matrix gives them
/// to rounding, so it is only used for data too large for ties between permutations to matter.
struct StructureShares: Sendable {

    /// The fewest genotypes (units × loci) the matrix is used for.
    static let matrixGenotypes = 1_000_000
    /// The most units the matrix is used for; it takes 4 bytes a pair, so 100 MB here.
    static let matrixUnits = 5_000

    /// The genotypes.
    private let data: StructureLoci
    /// The statistic.
    private let statistic: StructureSpec.Statistic
    /// The alleles shared, if they are used.
    private let shared: SharedAlleles?

    /// Whether the loci were added up into a matrix, rather than counted for each labelling.
    var usesMatrix: Bool { shared != nil }

    /// Prepares the genotypes.
    ///
    /// - Parameters:
    ///   - data: The genotypes and strata.
    ///   - statistic: The statistic to compute.
    ///   - matrix: Whether to use the matrix where the data allow it, or `nil` (the default) to decide by their size.
    init(_ data: StructureLoci, statistic: StructureSpec.Statistic, matrix: Bool? = nil) {
        self.data = data
        self.statistic = statistic
        let genotypes = data.unitCount * data.loci.count
        var sizes = [Int](repeating: 0, count: data.strata.count)
        for stratum in data.partition { sizes[stratum] += 1 }
        let pairs = sizes.reduce(0) { $0 + $1 * $1 / 2 }
        let isWorthwhile = genotypes >= Self.matrixGenotypes && data.unitCount <= Self.matrixUnits && pairs < genotypes
        let isPossible = statistic == .phiGeneCopies || statistic == .phiGenotypes
        shared = isPossible && (matrix ?? isWorthwhile) ? SharedAlleles(data) : nil
    }

    /// The share of the variance among strata.
    ///
    /// - Parameter partition: Each unit's stratum. Strata must keep their sizes from one call to the next.
    /// - Returns: The share, or NaN where it can't be estimated.
    func share(_ partition: [Int]) -> Double {
        if let shared {
            return shared.share(partition, strata: data.strata.count, ofGenotypes: statistic == .phiGenotypes)
        }
        switch statistic {
        case .phiGeneCopies, .phiGenotypes, .theta: return counted(partition)
        case .phiGametes:
            var workspace = data.makeWorkspace()
            var sigma = (0.0, 0.0), isEstimated = false
            for locus in data.loci {
                guard let parts = data.components(of: locus, partition: partition, workspace: &workspace)?.gametes
                else { continue }
                sigma = (sigma.0 + parts.sigma[0], sigma.1 + parts.sigma[1])
                isEstimated = true
            }
            return isEstimated ? sigma.0 / (sigma.0 + sigma.1) : .nan
        }
    }

    // MARK: - Counting

    /// The share from allele counts at each locus. The sums are taken in the order `StructureLoci` takes them, so that
    /// they round alike.
    private func counted(_ partition: [Int]) -> Double {
        let r = data.strata.count, slots = data.loci.map(\.alleleSlots).max() ?? 1
        // n, homozygotes and Σc² for each stratum; then the counts of alleles, and of heterozygotes with them.
        var strata = [Double](repeating: 0, count: 3 * r), counts = [Double](repeating: 0, count: 2 * r * slots)
        var totals = [Double](repeating: 0, count: slots)
        var sigma = (0.0, 0.0, 0.0), isEstimated = false
        partition.withUnsafeBufferPointer { partition in
            strata.withUnsafeMutableBufferPointer { strata in
                counts.withUnsafeMutableBufferPointer { counts in
                    totals.withUnsafeMutableBufferPointer { totals in
                        for locus in data.loci {
                            guard case .diploid(let first, let second) = locus.genotypes else { continue }
                            let scratch = Scratch(r: r, slots: locus.alleleSlots, strata: strata, counts: counts,
                                                  totals: totals)
                            scratch.count(locus.units, first, second, partition, statistic)
                            guard let parts = scratch.sigma(statistic) else { continue }
                            sigma = (sigma.0 + parts.0, sigma.1 + parts.1, sigma.2 + parts.2)
                            isEstimated = true
                        }
                    }
                }
            }
        }
        return isEstimated ? sigma.0 / (sigma.0 + sigma.1 + sigma.2) : .nan
    }

    /// The counts at one locus, in memory shared by all of them.
    private struct Scratch {
        /// The number of strata.
        let r: Int
        /// The number of counters a tally by allele index needs.
        let slots: Int
        /// For each stratum, the individuals, then the homozygotes, then the sums of squared allele counts.
        let strata: UnsafeMutableBufferPointer<Double>
        /// The copies of each allele in each stratum, then for θ the heterozygotes that carry it.
        let counts: UnsafeMutableBufferPointer<Double>
        /// The copies of each allele over all the strata.
        let totals: UnsafeMutableBufferPointer<Double>

        /// Counts what the statistic needs. The loops have no branches, which genotypes would make unpredictable.
        ///
        /// - Parameters:
        ///   - units: The individuals genotyped, by their position in the partition.
        ///   - first: The first allele of each.
        ///   - second: The second allele of each.
        ///   - partition: The stratum of every individual.
        ///   - statistic: The statistic to count for.
        func count(_ units: [Int], _ first: [UInt8], _ second: [UInt8], _ partition: UnsafeBufferPointer<Int>,
                   _ statistic: StructureSpec.Statistic) {
            let heterozygotes = statistic == .theta
            for i in 0..<(3 * r) { strata[i] = 0 }
            for i in 0..<((heterozygotes ? 2 : 1) * r * slots) { counts[i] = 0 }
            for u in 0..<slots { totals[u] = 0 }
            let hets = r * slots
            units.withUnsafeBufferPointer { units in
                first.withUnsafeBufferPointer { first in
                    second.withUnsafeBufferPointer { second in
                        for k in 0..<units.count {
                            let i = partition[units[k]], a = Int(first[k]), b = Int(second[k])
                            strata[i] += 1
                            counts[i * slots + a] += 1
                            counts[i * slots + b] += 1
                        }
                        if statistic == .phiGenotypes {
                            for k in 0..<units.count {
                                strata[r + partition[units[k]]] += first[k] == second[k] ? 1 : 0
                            }
                        } else if heterozygotes {
                            for k in 0..<units.count {
                                let i = partition[units[k]], differs = first[k] == second[k] ? 0.0 : 1
                                counts[hets + i * slots + Int(first[k])] += differs
                                counts[hets + i * slots + Int(second[k])] += differs
                            }
                        }
                    }
                }
            }
            for i in 0..<r where strata[i] > 0 {
                for u in 0..<slots {
                    let c = counts[i * slots + u]
                    totals[u] += c
                    strata[2 * r + i] += c * c
                }
            }
        }

        /// The variance components, or `nil` without two strata and more units than strata.
        ///
        /// - Parameter statistic: The statistic that was counted for.
        /// - Returns: The components among strata, among individuals within them and, for θ only, within individuals;
        ///   or `nil`.
        func sigma(_ statistic: StructureSpec.Statistic) -> (Double, Double, Double)? {
            var present = 0.0, total = 0.0, homozygotes = 0.0, sizeSquares = 0.0
            for i in 0..<r where strata[i] > 0 {
                present += 1
                total += strata[i]
                homozygotes += strata[r + i]
                sizeSquares += strata[i] * strata[i]
            }
            guard present >= 2, total > present else { return nil }
            if statistic == .theta { return weirCockerham(present, total, sizeSquares) }

            var squares = 0.0, within = 0.0
            for u in 0..<slots { squares += totals[u] * totals[u] }
            let isGenotypes = statistic == .phiGenotypes
            for i in 0..<r where strata[i] > 0 {
                let n = strata[i], c = strata[2 * r + i]
                within += isGenotypes ? (2 * n + 2 * strata[r + i] - c / n) / 2 : (2 * n - c / (2 * n)) / 2
            }
            let all = isGenotypes ? (2 * total + 2 * homozygotes - squares / total) / 2
                : (2 * total - squares / (2 * total)) / 2
            // Gene copies are twice as many, in each stratum and in all.
            let m = isGenotypes ? total : 2 * total, mSquares = isGenotypes ? sizeSquares : 4 * sizeSquares
            let n0 = (m - mSquares / m) / (present - 1), sigmaWithin = within / (m - present)
            return (((all - within) / (present - 1) - sigmaWithin) / n0, sigmaWithin, 0)
        }

        /// Weir and Cockerham's three components, added up over the alleles.
        private func weirCockerham(_ present: Double, _ total: Double, _ sizeSquares: Double)
            -> (Double, Double, Double) {
            let nc = (total - sizeSquares / total) / (present - 1), hets = r * slots
            var msAmong = 0.0, msIndividuals = 0.0, msWithin = 0.0
            for u in 0..<slots where totals[u] > 0 {
                let pBar = totals[u] / (2 * total)
                var among = 0.0, individuals = 0.0, within = 0.0
                for i in 0..<r where strata[i] > 0 {
                    let n = strata[i], p = counts[i * slots + u] / (2 * n), h = counts[hets + i * slots + u] / n
                    among += 2 * n * (p - pBar) * (p - pBar)
                    individuals += n * (2 * p * (1 - p) - h / 2)
                    within += n * h
                }
                msAmong += among / (present - 1)
                msIndividuals += individuals / (total - present)
                msWithin += within / (2 * total)
            }
            return ((msAmong - msIndividuals) / (2 * nc), (msIndividuals - msWithin) / 2, msWithin)
        }
    }
}
