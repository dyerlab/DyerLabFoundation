//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  attractiveForce.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation
import simd

/// Computes attractive force along an edge (Hooke's law).
///
/// Formula: F_a = (d - L_ideal)
///
/// - Parameters:
///   - distance: Current distance
///   - idealLength: Desired spring length (edge.weight × k)
///   - strength: Attraction strength multiplier
/// - Returns: Force magnitude (positive = pull, negative = push)
public func attractiveForce(distance: Float, idealLength: Float, strength: Float = 1.0) -> Float {
    strength * (distance - idealLength)
}
