//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DeltaBarDecomposition.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The split of the axis-oriented sum `|E|·Δ̄ = Σ Δ_{i→j}` into the part
/// reproduced by `S` (`Σᵢ Sᵢ nᵢ`) and the non-directional residual — gstudio's
/// `attr(, "dbar_decomposition")`.
public struct DeltaBarDecomposition: Sendable, Equatable {
    /// `Σ Δ_{i→j}` over all edges, oriented by `x`.
    public let sumDelta: Double
    /// `Σᵢ Sᵢ nᵢ`.
    public let reproduced: Double
    /// `sumDelta − reproduced`.
    public let residual: Double
}
