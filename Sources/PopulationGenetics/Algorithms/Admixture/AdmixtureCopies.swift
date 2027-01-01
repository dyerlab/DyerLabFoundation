//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureCopies.swift
//  PopulationGenetics
//
//  The allele copies an admixture model explains: how many of each allele each individual carries, over
//  every allele of every locus, with the arithmetic both estimation methods share.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Allele copies by individual and allele, over every locus.
struct AdmixtureCopies: Sendable {

    /// Copies of one allele in one individual.
    struct Cell: Sendable {
        /// The individual's index.
        let individual: Int
        /// The allele's position in ``AdmixtureCopies/alleles``.
        let allele: Int
        /// The number of copies.
        let copies: Double
    }

    /// Ancestry proportions (individual by cluster) and allele frequencies (cluster by allele), both row by row.
    struct Parameters: Sendable {
        /// The share of each individual's ancestry from each cluster.
        var ancestry: [Double]
        /// The frequency of each allele in each cluster.
        var frequencies: [Double]
    }

    /// The number of individuals.
    let individualCount: Int

    /// Each allele's locus and label; alleles are in label order within their locus.
    let alleles: [(locus: String, label: String)]

    /// The alleles of each locus, as ranges of ``alleles``.
    let loci: [Range<Int>]

    /// The non-zero counts, allele by allele and individual by individual within each.
    let cells: [Cell]

    /// The allele copies each individual carries over all loci.
    let copiesPerIndividual: [Double]

    /// Counts the copies.
    ///
    /// - Parameter matrix: The genotypes. Missing alleles are skipped.
    /// - Returns: `nil` if there are no genotypes.
    init?(matrix: GenotypeMatrix) {
        var alleles: [(locus: String, label: String)] = []
        var loci: [Range<Int>] = []
        var cells: [Cell] = []
        var totals = [Double](repeating: 0, count: matrix.individualCount)
        for (locus, column) in zip(matrix.loci, matrix.columns) {
            let codebook = column.codebook
            var rows = [[(Int, Double)]](repeating: [], count: codebook.count)
            for i in 0..<matrix.individualCount {
                guard let (a, b) = column.alleles(at: i) else { continue }
                if a == b {
                    if a != 0 { rows[Int(a)].append((i, 2)) }
                } else {
                    for allele in [a, b] where allele != 0 { rows[Int(allele)].append((i, 1)) }
                }
            }
            let present = codebook.alleleIndices.filter { !rows[Int($0)].isEmpty }
                .sorted { codebook.label(for: $0) < codebook.label(for: $1) }
            guard !present.isEmpty else { continue }
            let start = alleles.count
            for allele in present {
                for (i, copies) in rows[Int(allele)] {
                    cells.append(Cell(individual: i, allele: alleles.count, copies: copies))
                    totals[i] += copies
                }
                alleles.append((locus.name, codebook.label(for: allele)))
            }
            loci.append(start..<alleles.count)
        }
        guard !cells.isEmpty else { return nil }
        individualCount = matrix.individualCount
        self.alleles = alleles
        self.loci = loci
        self.cells = cells
        copiesPerIndividual = totals
    }

    /// Rescales each cluster's frequencies to sum to 1 within every locus.
    ///
    /// - Parameters:
    ///   - frequencies: Cluster by allele, changed in place.
    ///   - clusters: The number of clusters.
    func normalize(_ frequencies: inout [Double], clusters: Int) {
        let width = alleles.count
        for k in 0..<clusters {
            for locus in loci {
                var total = 0.0
                for a in locus { total += frequencies[k * width + a] }
                for a in locus { frequencies[k * width + a] /= total }
            }
        }
    }

    /// The log-likelihood of the copies.
    ///
    /// - Parameters:
    ///   - parameters: The ancestry and frequencies.
    ///   - clusters: The number of clusters.
    /// - Returns: Σ n log Σₖ qᵢₖ pₖₐ.
    func logLikelihood(_ parameters: Parameters, clusters: Int) -> Double {
        let width = alleles.count
        return cells.reduce(0.0) { sum, cell in
            var chance = 0.0
            for k in 0..<clusters {
                chance += parameters.ancestry[cell.individual * clusters + k]
                    * parameters.frequencies[k * width + cell.allele]
            }
            return sum + cell.copies * log(chance)
        }
    }

    /// Random parameters: exponential weights, rescaled. They are drawn in the order gstudio draws them.
    ///
    /// - Parameters:
    ///   - clusters: The number of clusters.
    ///   - rng: The generator.
    /// - Returns: A starting point.
    func randomStart(clusters: Int, using rng: inout RMersenneTwister) -> Parameters {
        var ancestry = [Double](repeating: 0, count: individualCount * clusters)
        for k in 0..<clusters {
            for i in 0..<individualCount { ancestry[i * clusters + k] = rng.exponential() }
        }
        for i in 0..<individualCount {
            let row = i * clusters..<(i + 1) * clusters
            let total = ancestry[row].reduce(0, +)
            for index in row { ancestry[index] /= total }
        }
        var frequencies = [Double](repeating: 0, count: clusters * alleles.count)
        for a in alleles.indices {
            for k in 0..<clusters { frequencies[k * alleles.count + a] = rng.exponential() }
        }
        normalize(&frequencies, clusters: clusters)
        return Parameters(ancestry: ancestry, frequencies: frequencies)
    }
}
