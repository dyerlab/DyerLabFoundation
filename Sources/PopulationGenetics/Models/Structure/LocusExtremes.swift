//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusExtremes.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Loci whose θ is 1, where populations are fixed for different alleles, or close to a half because of small samples.
///
/// Say an allele is found in just one population, where a single adult is genotyped. If that adult is homozygous, no
/// population varies and θ is 1. If it is heterozygous, the components of Weir and Cockerham's analysis are about
/// ¼ / (1 − s), −¼ and ½ over the number of adults, where s is the sum of the squared shares of the adults that are in
/// each population. So θ is 1 / (2 − s), which is 0.5 with many populations, 0.53 with ten and 0.56 with five. A
/// handful of genotypes does nearly the same. Many loci with a rare allele then share the same two values.
struct LocusExtremes: Sendable, Equatable {
    /// The fewest adults genotyped in a population that are enough.
    static let enough = 5
    /// The fewest loci close to a half through small samples that are worth pointing out.
    static let fewestExplained = 3
    /// The values that count as close to a half.
    static let half = 0.49...0.56
    /// How far θ moves without the small samples at a locus they explain.
    static let shift = 0.1

    /// The loci where θ is 1.
    var fixed = 0
    /// The loci where θ is close to a half.
    var half = 0
    /// The loci of the first kind that depend on small samples: without them θ changes by more than 0.1, or can't be
    /// estimated.
    var fixedBySmallSamples = 0
    /// The loci of the second kind that do.
    var halfBySmallSamples = 0

    /// Checks the loci.
    ///
    /// - Parameter data: The genotypes and populations.
    init(_ data: StructureLoci) {
        var workspace = data.makeWorkspace()
        let all = data.components(partition: data.partition, workspace: &workspace)
        for (locus, components) in zip(data.loci, all) {
            guard let theta = components?.value(.theta), theta.isFinite else { continue }
            let isFixed = theta > 0.999
            guard isFixed || Self.half.contains(theta) else { continue }
            if isFixed { fixed += 1 } else { half += 1 }
            guard case .diploid(let first, let second) = locus.genotypes else { continue }
            var counts = [Int](repeating: 0, count: data.strata.count)
            for unit in locus.units { counts[data.partition[unit]] += 1 }
            let kept = locus.units.indices.filter { counts[data.partition[locus.units[$0]]] >= Self.enough }
            guard kept.count < locus.units.count else { continue }
            let rest = StructureLoci.Locus(name: locus.name, alleleSlots: locus.alleleSlots,
                                           units: kept.map { locus.units[$0] },
                                           genotypes: .diploid(first: kept.map { first[$0] },
                                                               second: kept.map { second[$0] }))
            let without = data.components(of: rest, partition: data.partition, workspace: &workspace)?.value(.theta)
            guard without.map({ !$0.isFinite || abs($0 - theta) > Self.shift }) ?? true else { continue }
            if isFixed { fixedBySmallSamples += 1 } else { halfBySmallSamples += 1 }
        }
    }

    /// A remark on the loci with fixed differences.
    ///
    /// - Parameters:
    ///   - symbol: The statistic's symbol, whose value is 1 there too.
    ///   - word: The statistic as it is typed.
    /// - Returns: What the value means and how to leave the loci out, or `nil` if there are none.
    func fixedRemark(symbol: String, word: String) -> String? {
        guard fixed > 0 else { return nil }
        var text = "\(symbol) is 1 at \(Self.loci(fixed)) because of fixed differences: no population has more "
            + "than one allele there, and they don’t all have the same one."
        if fixedBySmallSamples > 0 {
            text += " At \(fixedBySmallSamples.formatted()) of them that depends on populations with fewer than "
                + "\(Self.enough) adults genotyped."
        }
        return text + " They can show where populations have been separated, but otherwise say little about how "
            + "much they differ. To leave them out: “filter loci where \(word) < 1”."
    }

    /// A remark on the loci where θ is close to a half because of small samples.
    ///
    /// - Parameter small: The populations with fewer than five adults.
    /// - Returns: What the value means and how to leave the samples or loci out, or `nil` for only a few loci.
    func halfRemark(small: [String]) -> String? {
        guard halfBySmallSamples >= Self.fewestExplained else { return nil }
        let text = "θ is close to 0.5 (0.49 to 0.56) at \(Self.loci(half)), and at \(halfBySmallSamples.formatted()) "
            + "of them that is due to small samples: a population with fewer than \(Self.enough) adults genotyped. "
        guard !small.isEmpty else {
            return text + "Every population has more adults than that, so genotypes are missing at those loci. To "
                + "leave them out: “remove loci where theta is between 0.49 and 0.56”."
        }
        let named = small.prefix(10).joined(separator: ", ") + (small.count > 10 ? " and \(small.count - 10) more" : "")
        return text + "To leave out the small samples (\(named)): “filter populations where N > \(Self.enough - 1)”."
    }

    /// A number of loci, in words.
    private static func loci(_ count: Int) -> String { count == 1 ? "1 locus" : "\(count.formatted()) loci" }
}
