//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentCounts.swift
//  PopulationGenetics
//
//  Diploid genotypes and per-stratum allele counts, laid out for the assignment and exclusion tests:
//  alleles in label order at each locus, strata in name order (gstudio's .assignment_data()).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Genotypes and per-stratum allele counts for the tests that ask which stratum an individual belongs to.
struct AssignmentCounts: Sendable {

    /// The strata, in name order.
    let strata: [String]

    /// Each individual's stratum, as an index into ``strata``.
    let membership: [Int]

    /// Each locus's genotypes, by individual, as ranks of the alleles in label order; `nil` where either allele is
    /// missing.
    let genotypes: [[(Int, Int)?]]

    /// Allele counts by locus, stratum and allele rank.
    let counts: [[[Double]]]

    /// Counts the alleles.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - strata: One stratum name per individual.
    /// - Returns: `nil` if there are no individuals or loci, or the strata don't match the individuals.
    init?(matrix: GenotypeMatrix, strata labels: [String]) {
        guard labels.count == matrix.individualCount, !labels.isEmpty, matrix.locusCount > 0 else { return nil }
        let strata = Set(labels).sorted()
        let index = Dictionary(uniqueKeysWithValues: strata.enumerated().map { ($1, $0) })
        let membership = labels.compactMap { index[$0] }
        var genotypes: [[(Int, Int)?]] = []
        var counts: [[[Double]]] = []
        for column in matrix.columns {
            let codebook = column.codebook
            let order = codebook.alleleIndices.sorted { codebook.label(for: $0) < codebook.label(for: $1) }
            var rank = [Int](repeating: 0, count: codebook.count)
            for (i, allele) in order.enumerated() { rank[Int(allele)] = i }
            var tally = [[Double]](repeating: [Double](repeating: 0, count: order.count), count: strata.count)
            genotypes.append(labels.indices.map { row in
                guard let (a, b) = column.alleles(at: row), a != 0, b != 0 else { return nil }
                let pair = (rank[Int(a)], rank[Int(b)])
                tally[membership[row]][pair.0] += 1
                tally[membership[row]][pair.1] += 1
                return pair
            })
            counts.append(tally)
        }
        self.strata = strata
        self.membership = membership
        self.genotypes = genotypes
        self.counts = counts
    }

    /// One stratum's allele frequencies at a locus.
    ///
    /// - Parameters:
    ///   - stratum: The stratum's index.
    ///   - locus: The locus's index.
    ///   - genotype: A genotype to leave out of the counts, or `nil`.
    /// - Returns: The frequencies by allele rank, all zero for a stratum with no genotypes left there, and whether
    ///   it had any.
    func frequencies(stratum: Int, locus: Int, leavingOut genotype: (Int, Int)?) -> (values: [Double], any: Bool) {
        var tally = counts[locus][stratum]
        if let genotype {
            tally[genotype.0] -= 1
            tally[genotype.1] -= 1
        }
        let total = tally.reduce(0, +)
        return total > 0 ? (tally.map { $0 / total }, true) : (tally.map { _ in 0 }, false)
    }
}
