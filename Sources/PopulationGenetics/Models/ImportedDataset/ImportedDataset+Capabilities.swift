//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Capabilities.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension ImportedDataset {

    /// The adults of the populations with at least some number of them, and each one's population.
    ///
    /// - Parameters:
    ///   - minimum: The fewest adults (default 1).
    ///   - level: The strata level, or `nil` (the default) for the populations.
    /// - Returns: The adults' rows and populations, and the populations left out.
    func adultsByStratum(atLeast minimum: Int = 1, level: String? = nil)
        -> (rows: [Int], names: [String], omitted: [String]) {
        let named = adultOrdinals.map { ($0, PopulationGraphBuilder.name(at: $0, level: level, in: self)) }
            .filter { !$0.1.isEmpty }
        let counts = named.reduce(into: [String: Int]()) { $0[$1.1, default: 0] += 1 }
        let kept = named.filter { counts[$0.1]! >= minimum }
        return (kept.map(\.0), kept.map(\.1), counts.filter { $0.value < minimum }.keys.sorted())
    }

    /// The positions of some loci.
    ///
    /// - Parameter names: Their names, or `nil` for every locus.
    /// - Returns: The positions, in the dataset's order.
    func locusIndices(_ names: [String]?) -> [Int] {
        guard let names else { return Array(matrix.loci.indices) }
        return matrix.loci.indices.filter { names.contains(matrix.loci[$0].name) }
    }

    /// What the minor allele frequency means at loci with more than two alleles, if there are any.
    ///
    /// - Parameter names: The loci's names, or `nil` for every locus.
    /// - Returns: The note, or `nil` if no locus has more than two alleles.
    func minorAlleleNote(loci names: [String]? = nil) -> ResultNote? {
        let adults = adultOrdinals
        let count = locusIndices(names).count { index in
            var seen = Set<UInt8>()
            for row in adults {
                guard let (a, b) = matrix.columns[index].alleles(at: row) else { continue }
                if a != 0 { seen.insert(a) }
                if b != 0 { seen.insert(b) }
                if seen.count > 2 { return true }
            }
            return false
        }
        guard count > 0 else { return nil }
        // It changes what the numbers mean.
        return .warning("\(count.reportText) \(count == 1 ? "locus has" : "loci have") more than two alleles. MAF "
                        + "there is the frequency of the second most common one. Ae takes all of them into account; "
                        + "with two alleles, a MAF of 0.05 is an Ae of 1.105.")
    }
}
