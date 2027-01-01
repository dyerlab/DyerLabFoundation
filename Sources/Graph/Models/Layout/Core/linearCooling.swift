//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  linearCooling.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation
import simd

/// Updates temperature using linear cooling.
///
/// - Parameters:
///   - initial: Initial temperature
///   - iteration: Current iteration number
///   - maxIterations: Maximum iterations
/// - Returns: New temperature value
public func linearCooling(initial: Float, iteration: Int, maxIterations: Int) -> Float {
    let progress = Float(iteration) / Float(maxIterations)
    return initial * (1.0 - progress)
}
