//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  benjaminiHochberg.swift
//  Matrix
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The false discovery rate at which each of several tests would be called, by Benjamini and Hochberg (1995).
///
/// Calling every test whose value is at most `q` keeps the expected share of false calls to `q` or less, if the tests
/// are independent.
///
/// - Parameter pValues: The tests' P-values.
/// - Returns: The adjusted values, in the same order: for the test ranked `k` of `n`, the smallest `p · n / rank` at
///   that rank or beyond, at most 1.
public func benjaminiHochberg(_ pValues: [Double]) -> [Double] {
    let count = Double(pValues.count)
    var adjusted = pValues, smallest = 1.0
    for (rank, index) in pValues.indices.sorted(by: { pValues[$0] < pValues[$1] }).enumerated().reversed() {
        smallest = min(smallest, pValues[index] * count / Double(rank + 1))
        adjusted[index] = smallest
    }
    return adjusted
}
