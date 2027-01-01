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
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A plot of results: its values and how to draw them.
public struct ResultPlot: Equatable, Sendable {
    /// The values, with roles for the axes.
    public var table: ResultTable
    /// How they are drawn.
    public var form: PlotForm
    /// The horizontal axis's label.
    public var xLabel: String
    /// The vertical axis's label.
    public var yLabel: String

    /// Creates a plot.
    ///
    /// - Parameters:
    ///   - table: The values, with roles for the axes, and the plot's caption.
    ///   - form: How they are drawn.
    ///   - xLabel: The horizontal axis's label (default none).
    ///   - yLabel: The vertical axis's label (default none).
    public init(_ table: ResultTable, form: PlotForm, xLabel: String = "", yLabel: String = "") {
        self.table = table
        self.form = form
        self.xLabel = xLabel
        self.yLabel = yLabel
    }
}
