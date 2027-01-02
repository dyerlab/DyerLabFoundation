//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultPlot.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A plot of results: its values and how to draw them.
public struct ResultPlot: Equatable, Sendable {
    /// The values, with roles for the axes.
    public let table: ResultTable
    /// How they are drawn.
    public let form: PlotForm
    /// The horizontal axis's label.
    public let xLabel: String
    /// The vertical axis's label.
    public let yLabel: String
    /// Lines fitted to the points of a scatter plot.
    public let lines: [PlotLine]
    /// How the values are spread, for a density (one shape) or violins (one for each group); otherwise empty.
    public let shapes: [PlotShape]

    /// Creates a plot, estimating the shapes of a density or of violins.
    ///
    /// - Parameters:
    ///   - table: The values, with roles for the axes, and the plot's caption.
    ///   - form: How they are drawn.
    ///   - xLabel: The horizontal axis's label (default none).
    ///   - yLabel: The vertical axis's label (default none).
    ///   - lines: Lines fitted to the points of a scatter plot (default none). Those that aren't finite are left out.
    public init(_ table: ResultTable, form: PlotForm, xLabel: String = "", yLabel: String = "",
                lines: [PlotLine] = []) {
        self.init(table, form: form, xLabel: xLabel, yLabel: yLabel, lines: lines, shapes: nil)
    }

    /// Creates a plot whose shapes may be known.
    ///
    /// - Parameters:
    ///   - table: The values, with roles for the axes, and the plot's caption.
    ///   - form: How they are drawn.
    ///   - xLabel: The horizontal axis's label.
    ///   - yLabel: The vertical axis's label.
    ///   - lines: Lines fitted to the points.
    ///   - shapes: The shapes, or `nil` to estimate them from the values.
    init(_ table: ResultTable, form: PlotForm, xLabel: String, yLabel: String, lines: [PlotLine],
         shapes: [PlotShape]?) {
        self.table = table
        self.form = form
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.lines = lines.filter { $0.intercept.isFinite && $0.slope.isFinite }
        self.shapes = shapes ?? PlotShape.shapes(of: table, form: form)
    }
}
