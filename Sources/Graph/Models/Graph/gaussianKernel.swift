//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  gaussianKernel.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Normalised Gaussian kernel over `distances`. The smallest exponent is
/// subtracted first so the terms cannot all underflow to zero (`0/0`) when
/// `sigma` is small relative to the distances — e.g. a node with many
/// near-equal neighbour distances.
///
/// - Parameters:
///   - distances: The distances.
///   - sigma: The kernel's bandwidth, σ.
/// - Returns: A weight for each distance; they sum to 1.
func gaussianKernel(_ distances: [Double], sigma: Double) -> [Double] {
    let z = distances.map { ($0 * $0) / (2.0 * sigma * sigma) }
    let zMin = z.min() ?? 0.0
    let raw = z.map { exp(-($0 - zMin)) }
    let total = raw.reduce(0, +)
    return raw.map { $0 / total }
}
