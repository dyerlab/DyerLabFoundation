//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SharedAlleles.swift
//  PopulationGenetics
//
//  The alleles each pair of individuals shares, summed over loci: the inner
//  products of their allele counts, x·y. Squared distances are x·x + y·y − 2x·y,
//  so this holds what a matrix of them would. Shuffling individuals among
//  strata is reordering its rows and columns together, which needs no
//  multiplication: only the pairs within each stratum are added up again.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// How many alleles each pair of individuals shares over all loci, when every one of them is genotyped at each.
struct SharedAlleles: Sendable {

    /// Individuals.
    private let n: Int
    /// The inner products of the allele counts, row by row. They are whole numbers, which `Float` holds exactly.
    private let products: [Float]
    /// The loci.
    private let loci: Double
    /// Homozygous genotypes, over all loci.
    private let homozygotes: Double
    /// All the products, summed.
    private let total: Double

    /// Adds up the loci.
    ///
    /// - Parameter data: The genotypes.
    /// - Returns: `nil` if a genotype is missing, the units are gametes, or there are no loci.
    init?(_ data: StructureLoci) {
        let n = data.unitCount
        // 4 is the most one locus adds, and Float holds whole numbers up to 2^24.
        guard n > 0, !data.loci.isEmpty, data.loci.count < 1 << 22,
              data.loci.allSatisfy({ $0.units.count == n }) else { return nil }
        var products = [Float](repeating: 0, count: n * n), added = products
        var homozygotes = 0
        var next = 0
        while next < data.loci.count {
            // About a thousand alleles at a time, so that memory doesn't grow with the loci.
            let start = next
            var width = 0
            repeat {
                width += data.loci[next].alleleSlots
                next += 1
            } while next < data.loci.count && width + data.loci[next].alleleSlots <= 1024
            // One row for each allele and a column for each individual.
            var counts = [Float](repeating: 0, count: width * n), transposed = counts
            var row = 0
            for locus in data.loci[start..<next] {
                guard case .diploid(let first, let second) = locus.genotypes else { return nil }
                // The units are in order, as all of them are here.
                for i in 0..<n {
                    counts[(row + Int(first[i])) * n + i] += 1
                    counts[(row + Int(second[i])) * n + i] += 1
                    if first[i] == second[i] { homozygotes += 1 }
                }
                row += locus.alleleSlots
            }
            vDSP_mtrans(counts, 1, &transposed, 1, vDSP_Length(n), vDSP_Length(width))
            vDSP_mmul(transposed, 1, counts, 1, &added, 1, vDSP_Length(n), vDSP_Length(n), vDSP_Length(width))
            products = vDSP.add(products, added)
        }
        self.n = n
        loci = Double(data.loci.count)
        self.homozygotes = Double(homozygotes)
        total = products.reduce(0) { $0 + Double($1) }
        self.products = products
    }

    /// The share of the variance among strata: Φ_ST, as the ratio of its components summed over loci.
    ///
    /// - Parameters:
    ///   - partition: Each individual's stratum.
    ///   - strata: The number of strata.
    ///   - ofGenotypes: Whether the units are genotypes rather than the two gene copies in each.
    /// - Returns: The share, or NaN without two strata and more individuals than strata.
    func share(_ partition: [Int], strata: Int, ofGenotypes: Bool) -> Double {
        var ends = [Int](repeating: 0, count: strata)
        for stratum in partition { ends[stratum] += 1 }
        let sizes = ends
        for s in 1..<max(strata, 1) { ends[s] += ends[s - 1] }
        var next = zip(ends, sizes).map { $0 - $1 }
        // The individuals, stratum by stratum.
        var members = [Int](repeating: 0, count: n)
        for (i, stratum) in partition.enumerated() {
            members[next[stratum]] = i
            next[stratum] += 1
        }
        let copies = ofGenotypes ? 1.0 : 2.0
        var between = 0.0
        products.withUnsafeBufferPointer { products in
            members.withUnsafeBufferPointer { members in
                for s in 0..<strata where sizes[s] > 0 {
                    var pairs = 0.0
                    for a in (ends[s] - sizes[s])..<ends[s] {
                        let row = members[a] * n
                        pairs += Double(products[row + members[a]])
                        var others = 0.0
                        for b in (ends[s] - sizes[s])..<a { others += Double(products[row + members[b]]) }
                        pairs += 2 * others
                    }
                    between += pairs / (copies * Double(sizes[s]))
                }
            }
        }
        let units = Double(n), m = copies * units
        // Each unit's product with itself: 1 per gene copy and locus, or for genotypes 4 if homozygous and 2 if not.
        let own = ofGenotypes ? 2 * units * loci + 2 * homozygotes : m * loci
        let within = (own - between) / 2, all = (own - total / m) / 2
        let present = Double(sizes.count { $0 > 0 })
        guard present >= 2, m > present else { return .nan }
        let squares = sizes.reduce(0) { $0 + copies * copies * Double($1 * $1) }
        let n0 = (m - squares / m) / (present - 1), sigmaWithin = within / (m - present)
        let sigmaAmong = ((all - within) / (present - 1) - sigmaWithin) / n0
        return sigmaAmong / (sigmaAmong + sigmaWithin)
    }
}
