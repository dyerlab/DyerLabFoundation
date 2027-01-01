//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  mergeNearTies.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// gstudio's `.merge_ties()`: sorted values closer than `tolerance · max|z|` to
/// their predecessor take the first value of their run.
///
/// - Parameters:
///   - z: The values to merge; non-finite values are left alone.
///   - tolerance: Relative tie tolerance (default `1e-10`).
/// - Returns: `z` with near-ties collapsed, in the original order.
package func mergeNearTies(_ z: [Double], tolerance: Double = 1e-10) -> [Double] {
    let finite = z.indices.filter { z[$0].isFinite }
    guard finite.count >= 2 else { return z }
    let order = finite.sorted { z[$0] < z[$1] }                        // R's order() is stable
    let sorted = order.map { z[$0] }
    let maxAbs = sorted.map { abs($0) }.max() ?? 0
    var result = z
    var runValue = sorted[0]
    for (position, index) in order.enumerated() {
        if position > 0 && sorted[position] - sorted[position - 1] > tolerance * maxAbs {
            runValue = sorted[position]
        }
        result[index] = runValue
    }
    return result
}
