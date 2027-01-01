//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  centerGravityForce.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation
import simd

/// Pull toward origin to prevent drift.
///
/// Formula: F_gravity = -k_center × position
///
/// - Parameters:
///   - position: Current position
///   - strength: Center gravity strength
/// - Returns: Force vector toward origin
public func centerGravityForce(position: SIMD3<Float>, strength: Float) -> SIMD3<Float> {
    -position * strength
}
