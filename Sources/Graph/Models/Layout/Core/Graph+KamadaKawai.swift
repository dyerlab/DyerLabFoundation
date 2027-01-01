//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Graph+KamadaKawai.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import simd

public extension Graph {

    /// A Kamada–Kawai layout, run to rest or to its last move.
    ///
    /// - Parameters:
    ///   - weighting: How edge weights become lengths (default
    ///     ``KamadaKawaiWeighting/flooredEdgeWeights(medianFraction:)``).
    ///   - initial: Starting positions, one for each node (default `nil`, a circle for each component, side by side).
    ///   - maxIterations: The moves allowed (default `nil`, 50 for each node).
    /// - Returns: A position for each node, in the graph's order.
    /// - Throws: ``KamadaKawaiError/nonPositiveWeight(_:)`` if an edge's length isn't a positive number.
    func kamadaKawaiLayout(weighting: KamadaKawaiWeighting = .flooredEdgeWeights(),
                           initial: [SIMD2<Double>]? = nil,
                           maxIterations: Int? = nil) throws -> [SIMD2<Double>] {
        var solver = try KamadaKawaiSolver(graph: self, weighting: weighting, initial: initial,
                                           maxIterations: maxIterations)
        solver.run()
        return solver.positions
    }
}
