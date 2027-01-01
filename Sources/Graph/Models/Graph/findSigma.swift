//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  findSigma.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Binary search for the Gaussian bandwidth `σ` whose neighbourhood
/// distribution has perplexity `targetPerplexity`. A port of the `find_sigma()`
/// closure inside gstudio's `asymmetric_weights()` (≥ 1.15.0): the target is
/// capped at `k − tolerance` for a node with `k` neighbours (`k` is the largest
/// perplexity it can reach), and `σ` is bracketed from the data,
/// `[max(1e-6, min d / 100), max(10, 10 · max d)]`. Returns the last midpoint
/// evaluated.
///
/// - Parameters:
///   - distances: The distances to the node's neighbors.
///   - targetPerplexity: The perplexity wanted.
///   - tolerance: How close the perplexity must come.
///   - maxIterations: The most halvings of the bracket.
/// - Returns: The bandwidth; 0.001 with fewer than two neighbors.
func findSigma(distances: [Double],
                       targetPerplexity: Double,
                       tolerance: Double,
                       maxIterations: Int) -> Double {
    let k = distances.count
    if k <= 1 { return 1e-3 }

    let effectiveTarget = min(targetPerplexity, Double(k) - tolerance)
    let maxDistance = distances.max() ?? 0.0
    let minPositive = distances.filter { $0 > 0 }.min() ?? 1.0

    var sigmaMin = max(1e-6, minPositive / 100.0)
    var sigmaMax = max(10.0, maxDistance * 10.0)
    var sigma = (sigmaMin + sigmaMax) / 2.0

    for _ in 0..<maxIterations {
        sigma = (sigmaMin + sigmaMax) / 2.0
        let perplexity = pow(2.0, shannonEntropy(gaussianKernel(distances, sigma: sigma)))
        if abs(perplexity - effectiveTarget) < tolerance { break }
        if perplexity > effectiveTarget {
            sigmaMax = sigma
        } else {
            sigmaMin = sigma
        }
    }

    return sigma
}
