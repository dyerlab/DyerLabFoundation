//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  mergedAttributes.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Merges two graphs' attributes on their shared nodes (see ``CongruenceTopology(_:_:)``).
///
/// - Parameters:
///   - first: Each shared node's attributes in the first graph.
///   - second: The same nodes' attributes in the second graph.
///   - same: Whether two values agree.
/// - Returns: Each shared node's merged attributes.
func mergedAttributes<Value>(_ first: [[String: Value]?], _ second: [[String: Value]?],
                                     same: (Value, Value) -> Bool) -> [[String: Value]] {
    let keys1 = Set(first.flatMap { $0.map { Array($0.keys) } ?? [] })
    let keys2 = Set(second.flatMap { $0.map { Array($0.keys) } ?? [] })
    var merged = [[String: Value]](repeating: [:], count: first.count)
    for key in keys1.union(keys2) {
        let v1 = first.map { $0?[key] }, v2 = second.map { $0?[key] }
        let agree = zip(v1, v2).allSatisfy { a, b in
            switch (a, b) {
            case (nil, nil): true
            case let (a?, b?): same(a, b)
            default: false
            }
        }
        for i in merged.indices {
            if !keys2.contains(key) || agree {
                merged[i][key] = v1[i]
            } else if !keys1.contains(key) {
                merged[i][key] = v2[i]
            } else {
                merged[i]["\(key).1"] = v1[i]
                merged[i]["\(key).2"] = v2[i]
            }
        }
    }
    return merged
}
