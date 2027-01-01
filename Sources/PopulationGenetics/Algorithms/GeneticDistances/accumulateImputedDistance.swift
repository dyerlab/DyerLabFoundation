//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  accumulateImputedDistance.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Accumulates one locus's imputed contribution directly into a running
/// distance total in a single O(n²) pass, without materializing an
/// intermediate per-locus `GeneticDistanceMatrix` — the `.impute` strategy's
/// counterpart to `accumulateDistanceAndCoverage`. No separate coverage
/// accumulator is needed here: imputation means every pair is scored at
/// every locus, so coverage is uniformly `lociArray.count`.
///
/// - Parameters:
///   - column: The locus to add.
///   - distance: The running distance total, updated in place.
func accumulateImputedDistance(column: any GenotypeColumn, into distance: inout GeneticDistanceMatrix) {
    let n = column.count

    if let biallelic = column as? BiallelicColumn {
        let freq = biallelic.frequencies()
        let imputedDosage = freq.N > 0 ? 2.0 * freq.frequency(forIndex: 2) : 0.0
        let dosages: [Double] = (0..<n).map { i in
            biallelic.dosage(at: i).map(Double.init) ?? imputedDosage
        }
        for i in 0..<n {
            for j in (i + 1)..<n {
                let delta = dosages[i] - dosages[j]
                distance[i, j] += delta * delta
            }
        }
        return
    }

    let freq = column.frequencies()
    let expected: [UInt8: Double] = Dictionary(
        uniqueKeysWithValues: freq.observedAlleleIndices.map { ($0, 2.0 * freq.frequency(forIndex: $0)) }
    )
    let vectors: [[UInt8: Double]] = (0..<n).map { i in
        if let (a, b) = column.alleles(at: i), a != 0, b != 0 {
            var v: [UInt8: Double] = [:]
            v[a, default: 0] += 1
            v[b, default: 0] += 1
            return v
        }
        return expected
    }

    for i in 0..<n {
        for j in (i + 1)..<n {
            var delta: [UInt8: Double] = [:]
            for (allele, c) in vectors[i] { delta[allele, default: 0] += c }
            for (allele, c) in vectors[j] { delta[allele, default: 0] -= c }
            distance[i, j] += delta.values.reduce(0.0) { $0 + $1 * $1 } / 2.0
        }
    }
}
