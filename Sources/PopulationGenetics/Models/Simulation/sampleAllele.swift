//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  sampleAllele.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Samples a single allele from a frequency map using the cumulative distribution function.
///
/// - Parameter freqMap: Dictionary of `[alleleName: frequency]`; frequencies must sum to 1.0.
/// - Returns: The sampled allele name, or the last allele as a fallback.
func sampleAllele(from freqMap: [String: Double]) -> String {
    let sortedAlleles = freqMap.keys.naturalSorted()
    let draw = Double.random(in: 0..<1)
    var cumulative = 0.0
    for allele in sortedAlleles {
        cumulative += freqMap[allele] ?? 0.0
        if draw < cumulative {
            return allele
        }
    }
    return sortedAlleles.last ?? ""
}
