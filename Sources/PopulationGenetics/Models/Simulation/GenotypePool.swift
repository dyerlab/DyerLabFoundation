//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypePool.swift
//  PopulationGenetics
//
//  Diploid genotypes held as integers for fast forward simulation: gstudio's genotype_matrix.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The individuals of a simulated generation.
///
/// Every individual is genotyped at every locus. Convert to a ``GenotypeMatrix`` with ``genotypeMatrix()`` for
/// analysis.
public struct GenotypePool: Sendable {

    /// One locus: its allele labels, and each individual's two alleles as positions in them.
    struct Locus: Sendable {
        /// The locus's name.
        let name: String
        /// The allele labels.
        var alleles: [String]
        /// Each individual's first allele.
        var first: [Int32]
        /// Each individual's second allele.
        var second: [Int32]
    }

    /// The loci.
    var loci: [Locus]

    /// The populations that still exist, in name order.
    public internal(set) var strata: [String]

    /// Each individual's population, as a position in ``strata``.
    var memberships: [Int]

    /// The number of individuals.
    public var individualCount: Int { memberships.count }

    /// The loci's names.
    public var locusNames: [String] { loci.map(\.name) }

    /// Each individual's population.
    public var individualStrata: [String] { memberships.map { strata[$0] } }

    /// Reads a starting generation.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes, with none missing.
    ///   - labels: Each individual's population.
    /// - Returns: `nil` if there are no individuals or loci, the labels don't match, or a genotype is missing.
    public init?(matrix: GenotypeMatrix, strata labels: [String]) {
        guard !labels.isEmpty, labels.count == matrix.individualCount, matrix.locusCount > 0 else { return nil }
        let strata = Set(labels).sorted()
        let position = Dictionary(uniqueKeysWithValues: strata.enumerated().map { ($1, $0) })
        var loci: [Locus] = []
        for (locus, column) in zip(matrix.loci, matrix.columns) {
            let pairs = labels.indices.compactMap { column.alleles(at: $0) }.filter { $0.0 != 0 && $0.1 != 0 }
            guard pairs.count == labels.count else { return nil }
            let used = Set(pairs.flatMap { [$0.0, $0.1] })
                .sorted { column.codebook.label(for: $0) < column.codebook.label(for: $1) }
            let index = Dictionary(uniqueKeysWithValues: used.enumerated().map { ($1, Int32($0)) })
            // Each genotype's alleles in label order, as gstudio stores them.
            let coded = pairs.map { (index[$0.0] ?? 0, index[$0.1] ?? 0) }
            loci.append(Locus(name: locus.name, alleles: used.map { column.codebook.label(for: $0) },
                              first: coded.map { min($0.0, $0.1) }, second: coded.map { max($0.0, $0.1) }))
        }
        self.loci = loci
        self.strata = strata
        memberships = labels.compactMap { position[$0] }
    }

    /// The genotypes for analysis, with alleles that have been lost left out.
    ///
    /// - Returns: The genotypes and each individual's population; `nil` if a locus has more than 255 alleles, the most
    ///   a ``GenotypeMatrix`` holds.
    public func genotypeMatrix() -> (matrix: GenotypeMatrix, strata: [String])? {
        var columns: [any GenotypeColumn] = []
        for locus in loci {
            let present = Set(locus.first).union(locus.second)
                .sorted { locus.alleles[Int($0)] < locus.alleles[Int($1)] }
            guard present.count < 256 else { return nil }
            let index = Dictionary(uniqueKeysWithValues: present.enumerated().map { ($1, UInt8($0 + 1)) })
            columns.append(MultiallelicColumn(
                codebook: AlleleCodebook(alleles: present.map { locus.alleles[Int($0)] }),
                left: locus.first.map { index[$0] ?? 0 }, right: locus.second.map { index[$0] ?? 0 }))
        }
        var counts = [Int](repeating: 0, count: strata.count)
        let individuals = memberships.map { k in
            counts[k] += 1
            return Individual(name: "\(strata[k])-\(counts[k])")
        }
        return (GenotypeMatrix(individuals: individuals, loci: loci.map { PopulationGenetics.Locus(name: $0.name) },
                               columns: columns), individualStrata)
    }

    /// Mutates allele copies in place (gstudio's `.gm_mutate()`).
    ///
    /// - Parameters:
    ///   - model: The mutation model.
    ///   - rng: The generator.
    mutating func mutate(_ model: MutationModel, using rng: inout RMersenneTwister) {
        guard model.rate > 0 else { return }
        let n = individualCount
        for l in loci.indices {
            let mutations = rng.binomial(size: 2 * n, probability: model.rate)
            guard mutations > 0 else { continue }
            var largest = Set(loci[l].first).union(loci[l].second).compactMap { Double(loci[l].alleles[Int($0)]) }.max()
                ?? 0
            for copy in rng.sampleIndicesNoReplacement(n: 2 * n, size: mutations) {
                let old = copy < n ? loci[l].first[copy] : loci[l].second[copy - n]
                guard let label = model.mutate(loci[l].alleles[Int(old)], largest: largest, labels: loci[l].alleles,
                                               using: &rng) else { continue }
                var index = loci[l].alleles.firstIndex(of: label)
                if index == nil {
                    loci[l].alleles.append(label)
                    index = loci[l].alleles.count - 1
                }
                let new = Int32(index ?? 0)
                if copy < n { loci[l].first[copy] = new } else { loci[l].second[copy - n] = new }
                if let number = Double(label) { largest = max(largest, number) }
            }
        }
    }
}
