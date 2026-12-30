//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeProfile.swift
//  PopulationGenetics
//
//  One individual's multilocus genotype by allele label, so it can be compared with reference frequencies
//  estimated from other data.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// One individual's genotype at each locus where it has both alleles.
public struct GenotypeProfile: Sendable, Hashable {

    /// A genotype at one locus.
    public struct Entry: Sendable, Hashable {

        /// The locus's name.
        public let locus: String

        /// One allele's label.
        public let first: String

        /// The other allele's label.
        public let second: String

        /// Creates a genotype.
        ///
        /// - Parameters:
        ///   - locus: The locus's name.
        ///   - first: One allele's label.
        ///   - second: The other allele's label.
        public init(locus: String, first: String, second: String) {
            self.locus = locus
            self.first = first
            self.second = second
        }

        /// Whether the two alleles are the same.
        public var isHomozygote: Bool { first == second }

        /// The genotype, `a:b`.
        public var genotype: String { "\(first):\(second)" }
    }

    /// The genotypes, in locus order.
    public let entries: [Entry]

    /// Creates a profile.
    ///
    /// - Parameter entries: The genotypes.
    public init(entries: [Entry]) {
        self.entries = entries
    }

    /// Reads one individual's genotypes, leaving out loci at which either allele is missing.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - individual: The individual's row.
    public init(matrix: GenotypeMatrix, individual: Int) {
        entries = zip(matrix.loci, matrix.columns).compactMap { locus, column in
            guard let (a, b) = column.alleles(at: individual), a != 0, b != 0 else { return nil }
            let labels = [column.codebook.label(for: a), column.codebook.label(for: b)].sorted()
            return Entry(locus: locus.name, first: labels[0], second: labels[1])
        }
    }
}
