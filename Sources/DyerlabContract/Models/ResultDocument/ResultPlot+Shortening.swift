//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultPlot+Shortening.swift
//  DyerlabContract
//
//  Violins that keep their shape with fewer values.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//


extension ResultPlot {
    /// The most values kept for a group.
    private static let valuesPerGroup = 200

    /// Violins drawn from evenly spaced quantiles of each group, which have nearly the same shape and mean.
    ///
    /// - Parameter limit: The most values to keep in all.
    /// - Returns: The plot, or `nil` if there are too many groups or the roles aren't bound.
    func shortenedViolins(toValues limit: Int) -> ResultPlot? {
        guard let x = table.columns.first(where: { $0.role == .x }),
              let y = table.columns.first(where: { $0.role == .y }) else { return nil }
        let groups = PlotShape.groups(of: table), count = min(Self.valuesPerGroup, limit / max(1, 2 * groups.count))
        guard count >= PlotShape.fewestForViolin else { return nil }
        let kept = groups.map { PlotShape.quantiles(of: $0.values, count: count) }
        let short = ResultTable([
            FigureColumn(name: x.name, role: .x, values: .text(zip(groups, kept).flatMap { group, values in
                Array(repeating: group.name, count: values.count)
            })),
            FigureColumn(name: y.name, role: .y, values: .numbers(kept.flatMap(\.self))),
        ], caption: table.caption)
        // The shapes are of all the values, not only those kept.
        return ResultPlot(short, form: form, xLabel: xLabel, yLabel: yLabel, lines: lines, shapes: shapes)
    }
}
