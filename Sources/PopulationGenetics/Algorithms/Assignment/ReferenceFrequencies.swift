//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ReferenceFrequencies.swift
//  PopulationGenetics
//
//  Allele frequencies by stratum and locus, keyed by label: the reference a genotype is compared with
//  (gstudio's frequencies() table).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// Allele frequencies by stratum and locus, for judging where a genotype could have come from.
public struct ReferenceFrequencies: Sendable {

    /// The stratum name used when the individuals aren't divided.
    public static let pooled = "All"

    /// The strata, in name order.
    public let strata: [String]

    /// The loci, in the data's order.
    public let loci: [String]

    /// Frequencies by locus name, then stratum index, then allele label. An allele a stratum lacks is absent.
    private let table: [String: [[String: Double]]]

    /// Estimates frequencies from genotypes.
    ///
    /// - Parameters:
    ///   - matrix: The reference individuals' genotypes.
    ///   - labels: One stratum name per individual, or `nil` (the default) to pool everyone as ``pooled``.
    /// - Returns: `nil` if there are no individuals or loci, or the strata don't match the individuals.
    public init?(matrix: GenotypeMatrix, strata labels: [String]? = nil) {
        let labels = labels ?? [String](repeating: Self.pooled, count: matrix.individualCount)
        guard labels.count == matrix.individualCount, !labels.isEmpty, matrix.locusCount > 0 else { return nil }
        let strata = Set(labels).sorted()
        let rows = Dictionary(grouping: labels.indices) { labels[$0] }
        var table: [String: [[String: Double]]] = [:]
        for (locus, column) in zip(matrix.loci, matrix.columns) {
            table[locus.name] = strata.map { stratum in
                let frequencies = column.frequencies(over: rows[stratum] ?? [])
                return Dictionary(uniqueKeysWithValues: frequencies.observedAlleleIndices.map {
                    (column.codebook.label(for: $0), frequencies.frequency(forIndex: $0))
                })
            }
        }
        self.strata = strata
        self.loci = matrix.loci.map(\.name)
        self.table = table
    }

    /// One allele's frequency in every stratum.
    ///
    /// - Parameters:
    ///   - allele: The allele's label.
    ///   - locus: The locus's name.
    /// - Returns: Frequencies in the order of ``strata`` (0 where a stratum lacks the allele), or `nil` for a locus
    ///   the reference doesn't have.
    public func frequencies(of allele: String, atLocus locus: String) -> [Double]? {
        table[locus]?.map { $0[allele] ?? 0 }
    }
}
