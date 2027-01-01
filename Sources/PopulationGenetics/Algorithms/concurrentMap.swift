//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  concurrentMap.swift
//  PopulationGenetics
//
//  Independent pieces of a simulation or fit computed on several cores, with the results in order.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Dispatch
import Synchronization

/// Computes independent values on several cores.
///
/// Random numbers must be drawn beforehand: the pieces run in no particular order.
///
/// - Parameters:
///   - count: How many values to compute.
///   - body: Computes the value at an index.
/// - Returns: The values, in index order.
func concurrentMap<Value: Sendable>(count: Int, _ body: @Sendable (Int) -> Value) -> [Value] {
    let results = Mutex([Value?](repeating: nil, count: count))
    DispatchQueue.concurrentPerform(iterations: count) { index in
        let value = body(index)
        results.withLock { $0[index] = value }
    }
    return results.withLock { $0 }.compactMap { $0 }
}
