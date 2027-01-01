//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  concurrentRows.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Computes a grid's rows on several cores.
///
/// - Parameters:
///   - count: The number of rows.
///   - row: One row's cells.
/// - Returns: Every row's cells in order.
func concurrentRows<Cell: Sendable>(_ count: Int, _ row: @Sendable (Int) -> [Cell]) -> [Cell] {
    var rows = [[Cell]](repeating: [], count: count)
    rows.withUnsafeMutableBufferPointer { buffer in
        nonisolated(unsafe) let slots = buffer
        DispatchQueue.concurrentPerform(iterations: count) { slots[$0] = row($0) }
    }
    return rows.flatMap { $0 }
}
