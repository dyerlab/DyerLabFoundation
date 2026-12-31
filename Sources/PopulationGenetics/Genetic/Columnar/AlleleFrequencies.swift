//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AlleleFrequencies.swift
//  PopulationGenetics
//
//  Columnar core: an incremental allele-count accumulator keyed by `UInt8`
//  allele index. Value type so it is cheap to copy for permutation/null-model
//  work and `Sendable` for parallel reduction. Supports symmetric add/remove
//  so individuals can be reconfigured across groupings without a full rebuild.
//
//  Created by Rodney Dyer on 2026.07.14.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Accumulated allele counts and diversity statistics for a set of genotypes
/// at a single locus.
///
/// Counts are indexed by allele index (see `AlleleCodebook`); slot `0` is the
/// NULL allele and is never counted. Build one for "all individuals" or one per
/// stratum, feeding genotypes via `add(left:right:)`; `remove(left:right:)`
/// reverses an addition exactly.
public struct AlleleFrequencies: Sendable {

    /// Allele counts indexed by allele index. `counts[0]` (NULL) stays at 0.
    public private(set) var counts: [Double]

    /// Number of heterozygous genotypes accumulated.
    public private(set) var numHets: Double

    /// Number of (non-empty) genotypes accumulated.
    public private(set) var numGenos: Double

    /// Creates an accumulator with `alleleSlots` count slots (including NULL at index 0).
    ///
    /// - Parameter alleleSlots: Total number of slots; must be ≥ 1.
    public init(alleleSlots: Int) {
        precondition(alleleSlots >= 1, "Need at least the NULL slot")
        self.counts = [Double](repeating: 0.0, count: alleleSlots)
        self.numHets = 0.0
        self.numGenos = 0.0
    }

    /// Creates an accumulator sized to a codebook.
    ///
    /// - Parameter codebook: The codebook whose slot count to match.
    public init(codebook: AlleleCodebook) {
        self.init(alleleSlots: codebook.count)
    }
}

// MARK: - Incremental accumulation

extension AlleleFrequencies {

    /// Adds one genotype expressed as a pair of allele indices.
    ///
    /// A gamete index of `0` is treated as absent: two zeros is an empty
    /// genotype (ignored), one zero is haploid (one allele counted).
    ///
    /// - Parameters:
    ///   - left: The left allele index.
    ///   - right: The right allele index.
    public mutating func add(left: UInt8, right: UInt8) {
        let lPresent = left != 0
        let rPresent = right != 0
        if !lPresent && !rPresent { return }

        if lPresent && rPresent {
            counts[Int(left)] += 1.0
            counts[Int(right)] += 1.0
            if left != right { numHets += 1.0 }
        } else {
            counts[Int(lPresent ? left : right)] += 1.0
        }
        numGenos += 1.0
    }

    /// Reverses a previous `add(left:right:)` with the same indices.
    ///
    /// - Parameters:
    ///   - left: The left allele index.
    ///   - right: The right allele index.
    public mutating func remove(left: UInt8, right: UInt8) {
        let lPresent = left != 0
        let rPresent = right != 0
        if !lPresent && !rPresent { return }

        if lPresent && rPresent {
            counts[Int(left)] -= 1.0
            counts[Int(right)] -= 1.0
            if left != right { numHets -= 1.0 }
        } else {
            counts[Int(lPresent ? left : right)] -= 1.0
        }
        numGenos -= 1.0
    }
}

// MARK: - Counts and frequencies

extension AlleleFrequencies {

    /// Total number of counted alleles (the frequency denominator).
    public var N: Double { counts.reduce(0.0, +) }

    /// Non-null allele indices actually observed (count > 0).
    public var observedAlleleIndices: [UInt8] {
        (1..<counts.count).filter { counts[$0] > 0.0 }.map { UInt8($0) }
    }

    /// Returns the count for a specific allele index.
    ///
    /// - Parameter index: The allele index.
    /// - Returns: The allele's count, or `0` for an out-of-range index.
    public func count(forIndex index: UInt8) -> Double {
        let i = Int(index)
        return i < counts.count ? counts[i] : 0.0
    }

    /// Returns the frequency of an allele index, or `NaN` when no data exists.
    ///
    /// - Parameter index: The allele index.
    /// - Returns: The allele's frequency, or `NaN` if nothing has been counted.
    public func frequency(forIndex index: UInt8) -> Double {
        let n = N
        return n > 0 ? count(forIndex: index) / n : Double.nan
    }

    /// Frequencies for every non-null slot (`1..<count`), or `[]` when empty.
    ///
    /// - Returns: One frequency per non-null slot, in index order.
    public func frequencies() -> [Double] {
        let n = N
        guard n > 0 else { return [] }
        return (1..<counts.count).map { counts[$0] / n }
    }
}

// MARK: - Diversity statistics

extension AlleleFrequencies {

    /// Allelic richness: number of distinct non-null alleles observed.
    public var A: Double { Double(observedAlleleIndices.count) }

    /// Number of common alleles (frequency ≥ 5%).
    public var A95: Double { Double(frequencies().filter { $0 >= 0.05 }.count) }

    /// Effective number of alleles: `1 / Σ p²`, or 0 when empty.
    public var Ae: Double {
        let sumSq = frequencies().map { $0 * $0 }.reduce(0.0, +)
        return sumSq > 0.0 ? 1.0 / sumSq : 0.0
    }

    /// Minor allele frequency: that of the second most common allele, so `0` with one allele, or `NaN` when empty.
    ///
    /// It says nothing about any other alleles, which ``Ae`` takes into account. With two alleles they are the same
    /// thing, `Ae = 1 / (MAF² + (1 − MAF)²)`: a MAF of 0.05 is an Ae of 1.105. It is a ratio of counts, so that a locus
    /// at exactly 0.05 isn't over it by rounding.
    public var MAF: Double { N > 0 ? (counts.sorted(by: >).dropFirst().first ?? 0) / N : .nan }

    /// Observed heterozygosity: heterozygotes / genotypes, or `NaN` when empty.
    public var Ho: Double { numGenos > 0 ? numHets / numGenos : Double.nan }

    /// Expected heterozygosity (Nei's gene diversity): `1 - Σ p²`.
    public var He: Double {
        1.0 - frequencies().map { $0 * $0 }.reduce(0.0, +)
    }

    /// Wright's inbreeding coefficient, `1 − Ho / He`, or `NaN` when He is zero or nothing was counted.
    public var Fis: Double {
        let he = He
        return numGenos > 0 && he > 0 ? 1 - Ho / he : .nan
    }

    /// The locus polymorphic index, `Σ p(1 − p)`, as gstudio's `Pe()` gives it.
    public var Pe: Double {
        frequencies().reduce(0.0) { $0 + $1 * (1 - $1) }
    }

    /// Shannon's information index, `−Σ p ln p`, with the natural logarithm as in GenAlEx and gstudio's `Sh()`.
    public var Sh: Double {
        -frequencies().filter { $0 > 0 }.reduce(0.0) { $0 + $1 * log($1) }
    }

    /// The probability of excluding a random male as the father when the mother is known (Jamieson & Taylor
    /// 1997), `Σᵢ pᵢ(1 − pᵢ)² − ½ Σᵢ≠ⱼ pᵢ²pⱼ²(4 − 3pᵢ − 3pⱼ)`, as gstudio's `Pex()` gives it.
    public var Pex: Double {
        let p = frequencies().filter { $0 > 0 }
        var single = 0.0, pairs = 0.0
        for (i, pi) in p.enumerated() {
            single += pi * (1 - pi) * (1 - pi)
            for (j, pj) in p.enumerated() where j != i { pairs += pi * pi * pj * pj * (4 - 3 * pi - 3 * pj) }
        }
        return single - 0.5 * pairs
    }
}

// MARK: - Markdown rendering

extension AlleleFrequencies {

    /// Renders the frequencies as a single Markdown table row.
    ///
    /// - Parameters:
    ///   - codebook: The codebook used to order/label alleles.
    ///   - indices: Optional explicit allele indices; defaults to all non-null.
    /// - Returns: A row like `| 0.2500 | 0.7500 |`.
    public func asMarkdownTableRow(codebook: AlleleCodebook, indices: [UInt8]? = nil) -> String {
        let idx = indices ?? codebook.alleleIndices
        let cells = idx.map { String(format: "%.4f", frequency(forIndex: $0)) }
        return "| " + cells.joined(separator: " | ") + " |"
    }

    /// Renders a complete Markdown table (header + separator + frequency row).
    ///
    /// - Parameter codebook: The codebook used to order and label alleles.
    /// - Returns: A three-line Markdown table.
    public func asMarkdownTable(codebook: AlleleCodebook) -> String {
        let idx = codebook.alleleIndices
        let header = "| " + idx.map { codebook.label(for: $0) }.joined(separator: " | ") + " |"
        let sep = "| " + idx.map { _ in "---" }.joined(separator: " | ") + " |"
        return [header, sep, asMarkdownTableRow(codebook: codebook, indices: idx)].joined(separator: "\n")
    }
}
