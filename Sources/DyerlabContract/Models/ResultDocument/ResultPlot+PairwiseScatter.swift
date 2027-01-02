//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultPlot+PairwiseScatter.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension ResultPlot {

    /// Creates a scatter plot of pairs, such as genetic against geographic distance, with each series' fitted line.
    ///
    /// The units of each pair are in the columns `from` and `to`, so a program can name the pair a point stands for.
    ///
    /// - Parameters:
    ///   - scatter: The pairs.
    ///   - caption: What the plot shows (default nothing).
    public init(_ scatter: PairwiseScatter, caption: String = "") {
        let points = scatter.points, hasKinds = scatter.series.count > 1
        // Columns need different names, which the axes don't always have.
        let labels = [scatter.xLabel, scatter.yLabel]
        let names = Set(labels + ["from", "to", "series"]).count == 5 && !labels.contains("") ? labels : ["x", "y"]
        var columns = [
            FigureColumn(name: "from", role: .from, values: .text(points.map(\.from))),
            FigureColumn(name: "to", role: .to, values: .text(points.map(\.to))),
            FigureColumn(name: names[0], role: .x, values: .numbers(points.map(\.x))),
            FigureColumn(name: names[1], role: .y, values: .numbers(points.map(\.y))),
        ]
        if hasKinds {
            columns.append(FigureColumn(name: "series", role: .series, values: .text(scatter.series.flatMap { series in
                series.points.map { _ in series.name }
            })))
        }
        self.init(ResultTable(columns, caption: caption), form: .scatter, xLabel: scatter.xLabel,
                  yLabel: scatter.yLabel, lines: scatter.series.compactMap { series in
            series.line.map { PlotLine(series: hasKinds ? series.name : nil, intercept: $0.intercept, slope: $0.slope) }
        })
    }
}
