//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ValueSpread.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabCore
import Foundation
import PresentationZen

/// Statistics with one value for each of some things, such as loci or populations, and how those values are spread.
struct ValueSpread {
    /// The fewest values drawn as a density.
    private static let fewestForDensity = 5

    /// What each value is for.
    var names: [String]
    /// What they are, in the singular, such as "locus".
    var unit: String
    /// What they are, in the plural.
    var units: String
    /// The statistics, with their values in the order of the names.
    var statistics: [LocusValues.Statistic]

    /// A density plot of each statistic.
    ///
    /// - Returns: The plots, and a note for each statistic that has none.
    func densities() -> (blocks: [ResultDocument.Block], notes: [ResultNote]) {
        var blocks: [ResultDocument.Block] = [], notes: [ResultNote] = []
        for statistic in statistics {
            let values = statistic.sorted
            guard values.count >= Self.fewestForDensity, values.first != values.last else {
                // It explains a figure that isn't there, so it stays in view.
                notes.append(.warning(values.count < Self.fewestForDensity
                    ? "\(statistic.symbol) has values for \(values.count) \(units), too few for a density."
                    : "\(statistic.symbol) is the same for every \(unit), so there is no density to draw."))
                continue
            }
            // The names aren't drawn, but copying the values is of little use without them.
            let indices = statistic.values.indices.filter { statistic.values[$0]?.isFinite == true }
            let columns = [
                FigureColumn(name: unit, values: .text(indices.map { names[$0] })),
                FigureColumn(name: statistic.symbol, role: .y, values: .numbers(indices.map { statistic.values[$0] })),
            ]
            let caption = "Density of \(statistic.symbol) across \(values.count.reportText) \(units). The curve is "
                + "smoothed, so it runs a little past the lowest and highest values."
            blocks.append(.plot(ResultPlot(ResultTable(columns, caption: caption), form: .density,
                                           xLabel: statistic.name, yLabel: "Density")))
        }
        return (blocks, notes)
    }

    /// Each statistic's mean, spread and range.
    ///
    /// - Parameter caption: What the table shows.
    /// - Returns: A row for each statistic, with its multilocus value if it has one.
    func summary(caption: String) -> ResultTable {
        let sorted = statistics.map(\.sorted)
        func column(_ name: String, _ value: ([Double]) -> Double) -> FigureColumn {
            FigureColumn(name: name, values: .numbers(sorted.map { $0.isEmpty ? nil : value($0) }))
        }
        var columns = [
            FigureColumn(name: "statistic", values: .text(statistics.map(\.symbol))),
            FigureColumn(name: units, values: .numbers(sorted.map { Double($0.count) })),
            column("mean") { $0.mean() },
            FigureColumn(name: "SD", values: .numbers(sorted.map { $0.count > 1 ? $0.sd() : nil })),
            column("lowest") { $0[0] }, column("25%") { $0.quantile(0.25) }, column("median") { $0.quantile(0.5) },
            column("75%") { $0.quantile(0.75) }, column("highest") { $0[$0.count - 1] },
        ]
        if statistics.contains(where: { $0.multilocus != nil }) {
            columns.insert(FigureColumn(name: "multilocus", values: .numbers(statistics.map(\.multilocus))), at: 1)
        }
        if statistics.contains(where: { !$0.pValues.isEmpty }) {
            columns.append(FigureColumn(name: "multilocus P", values: .numbers(statistics.map(\.multilocusP))))
            columns.append(FigureColumn(name: "\(units) with P < 0.05", values: .numbers(statistics.map { statistic in
                statistic.pValues.isEmpty ? nil : Double(statistic.pValues.count { ($0 ?? 1) < 0.05 })
            })))
        }
        return ResultTable(columns, caption: caption)
    }
}
