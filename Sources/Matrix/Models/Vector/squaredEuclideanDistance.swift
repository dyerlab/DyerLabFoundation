//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  squaredEuclideanDistance.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Accelerate

/// Estimates squared distance between two vectors
///
/// - Parameters:
///   - vec1: The first vector
///   - vec2: The second vector
/// - Returns: The distance between them
public func squaredEuclideanDistance(_ vec1: Vector, _ vec2: Vector) -> Double {
    var diff = [Double](repeating: 0.0, count: vec1.count)
    vDSP_vsubD(vec2, 1, vec1, 1, &diff, 1, vDSP_Length(vec1.count))

    var sumsq: Double = 0
    vDSP_svesqD(diff, 1, &sumsq, vDSP_Length(vec1.count))
    return sumsq
}
