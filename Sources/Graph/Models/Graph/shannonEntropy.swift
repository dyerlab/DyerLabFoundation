//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  shannonEntropy.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Shannon entropy `−Σ p·log₂ p` over the positive entries of `p`.
///
/// - Parameter p: The probabilities.
/// - Returns: The entropy, in bits.
func shannonEntropy(_ p: [Double]) -> Double {
    -p.reduce(0.0) { partial, value in
        value > 0 ? partial + value * log2(value) : partial
    }
}
