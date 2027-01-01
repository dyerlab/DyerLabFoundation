//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Vector+Equality.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Equality Operator
///
/// - Parameters:
///   - lhs: The left vector
///   - rhs: The right vector
/// - Returns: A boolean indicating the elementwise equality of the values in each.
public func ==(lhs: Vector, rhs: Vector) -> Bool {
    guard lhs.count == rhs.count else { return false }
    return zip(lhs, rhs).allSatisfy { (l, r) in
        fabs(l.distance(to: r)) <= Double.leastNormalMagnitude
    }
}
