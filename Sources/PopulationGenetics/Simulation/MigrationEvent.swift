//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MigrationEvent.swift
//  PopulationGenetics
//
//  A migration matrix and the generations it applies to, a port of gstudio's migration_event().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Migration among simulated populations over a span of generations.
public struct MigrationEvent: Sendable, Hashable {

    /// The populations, in the order of ``rates``.
    public let strata: [String]

    /// The fraction of each population (row) that moves to every population (column); each row sums to 1.
    public let rates: [[Double]]

    /// The generations it applies to.
    public let generations: ClosedRange<Int>

    /// Creates an event.
    ///
    /// - Parameters:
    ///   - matrix: Square and row-stochastic, with rows and columns named by population in the same order.
    ///   - generations: The first and last generation it applies to (default all of them).
    /// - Returns: `nil` if the matrix isn't square, named and row-stochastic, or the span starts before 1.
    public init?(_ matrix: Matrix, generations: ClosedRange<Int> = 1...Int.max) {
        let rates = (0..<matrix.rows).map { i in (0..<matrix.cols).map { matrix[i, $0] } }
        guard matrix.rows == matrix.cols, matrix.rows > 0, matrix.rowNames == matrix.colNames,
              Set(matrix.rowNames).count == matrix.rows, generations.lowerBound >= 1,
              rates.allSatisfy({ row in row.allSatisfy { $0 >= 0 } && abs(row.reduce(0, +) - 1) <= 1e-8 }) else {
            return nil
        }
        strata = matrix.rowNames
        self.rates = rates
        self.generations = generations
    }

    /// The rates among some of the populations.
    ///
    /// - Parameter names: The populations, in the order wanted.
    /// - Returns: The rates, whose rows sum to less than 1 where a population is left out; `nil` if one is unknown.
    func rates(among names: [String]) -> [[Double]]? {
        let position = Dictionary(uniqueKeysWithValues: strata.enumerated().map { ($1, $0) })
        let rows = names.compactMap { position[$0] }
        return rows.count == names.count ? rows.map { i in rows.map { rates[i][$0] } } : nil
    }
}
