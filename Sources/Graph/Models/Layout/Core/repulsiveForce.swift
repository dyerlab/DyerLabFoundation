//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  repulsiveForce.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation
import simd

/// Computes repulsive force between two nodes.
///
/// Formula: F_r = k² / d²  (inverse square law)
///
/// - Parameters:
///   - k: Ideal spring length parameter
///   - distance: Current distance between nodes
///   - strength: Repulsion strength multiplier
/// - Returns: Force magnitude
public func repulsiveForce(k: Float, distance: Float, strength: Float = 1.0) -> Float {
    guard distance > 0.01 else { return 10000.0 }
    return strength * (k * k) / (distance * distance)
}
