//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PrincipalComponentsReport.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// The tables and plot of a principal component analysis, shared by tables and genotypes.
package struct PrincipalComponentsReport {
    /// The components' standard deviations.
    package let sdev: Vector
    /// The loadings, a row per variable; or `nil` to leave them out.
    package let rotation: Matrix?
    /// The scores, a row per unit.
    package let scores: Matrix
    /// The variables' names.
    package let variables: [String]
    /// The units' names.
    package let units: [String]
    /// A further column of the scores table, such as each unit's population.
    package let grouping: FigureColumn?

    /// Creates a report.
    ///
    /// - Parameters:
    ///   - sdev: The components' standard deviations.
    ///   - rotation: The loadings, a row per variable; or `nil` to leave them out.
    ///   - scores: The scores, a row per unit.
    ///   - variables: The variables' names.
    ///   - units: The units' names.
    ///   - grouping: A further column of the scores table, such as each unit's population.
    package init(sdev: Vector, rotation: Matrix?, scores: Matrix, variables: [String], units: [String],
                 grouping: FigureColumn? = nil) {
        self.sdev = sdev
        self.rotation = rotation
        self.scores = scores
        self.variables = variables
        self.units = units
        self.grouping = grouping
    }

    /// Writes the report.
    ///
    /// - Parameter wanted: How many components to report.
    /// - Returns: Variance, loadings, scores, and a plot of the first two components.
    package func blocks(_ wanted: Int) -> [ResultDocument.Block] {
        let count = min(wanted, sdev.count, scores.cols)
        let total = sdev.reduce(0) { $0 + $1 * $1 }
        let shares = sdev.map { total > 0 ? $0 * $0 / total : 0 }
        let names = (1...count).map { "PC\($0)" }
        func columns(of matrix: Matrix) -> [FigureColumn] {
            names.indices.map { FigureColumn(name: names[$0], values: .numbers(matrix.getCol(c: $0))) }
        }
        var blocks: [ResultDocument.Block] = []
        if count >= 2 {
            blocks.append(.plot(ResultPlot(ResultTable([
                FigureColumn(name: "PC1", role: .x, values: .numbers(scores.getCol(c: 0))),
                FigureColumn(name: "PC2", role: .y, values: .numbers(scores.getCol(c: 1))),
            ]), form: .scatter, xLabel: "PC1", yLabel: "PC2")))
        }
        blocks.append(.table(ResultTable([
            FigureColumn(name: "component", values: .text(names)),
            FigureColumn(name: "sd", values: .numbers(Array(sdev.prefix(count)))),
            FigureColumn(name: "variance share", values: .numbers(Array(shares.prefix(count)))),
            FigureColumn(name: "cumulative", values: .numbers((1...count).map { shares.prefix($0).reduce(0, +) })),
        ], caption: "Each component’s share of the total variance.")))
        if let rotation {
            blocks.append(.table(ResultTable([FigureColumn(name: "variable", values: .text(variables))]
                                             + columns(of: rotation),
                                             caption: "Loadings. A component’s sign is arbitrary.")))
        }
        let label = [FigureColumn(name: "unit", values: .text(units))] + (grouping.map { [$0] } ?? [])
        blocks.append(.table(ResultTable(label + columns(of: scores), caption: "Scores.")))
        return blocks
    }
}
