//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ScatterPlotWithTrendline.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2024.02.10.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A quantitative scatter plot overlaid with a fitted trendline.
///
/// The line endpoints are derived from the `x` role's range via
/// ``DataTable/trendline(intercept:slope:)``.
public struct ScatterPlotWithTrendline: View {
    /// The table to plot; bind quantitative `x`/`y` roles (and optionally `label`).
    public var table: DataTable
    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String
    /// The trendline's slope.
    public var lineSlope: Double
    /// The trendline's value at `x = 0`.
    public var lineIntercept: Double
    /// The trendline's color.
    public var lineColor: Color
    /// Whether to annotate each point with its `label`-role value.
    public var showAnnotations: Bool
    /// Whether to draw an "R² = ..." annotation using `r2`.
    public var showStats: Bool
    /// The point color.
    public var pointColor: Color
    /// The coefficient of determination to display when `showStats` is `true`; ignored otherwise.
    public var r2: Double?

    /// Creates a scatter plot with an overlaid trendline.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind quantitative `x`/`y` roles (and optionally `label`).
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - lineSlope: The trendline's slope.
    ///   - lineIntercept: The trendline's value at `x = 0`.
    ///   - lineColor: The trendline's color.
    ///   - showAnnotations: Whether to annotate each point with its `label`-role value.
    ///   - showStats: Whether to draw an "R² = ..." annotation using `r2`.
    ///   - pointColor: The point color.
    ///   - r2: The coefficient of determination to display when `showStats` is `true`;
    ///     ignored otherwise.
    public init(_ table: DataTable,
                xLabel: String,
                yLabel: String,
                lineSlope: Double,
                lineIntercept: Double,
                lineColor: Color = .red,
                showAnnotations: Bool = false,
                showStats: Bool = false,
                pointColor: Color = .primary,
                r2: Double? = nil) {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.lineSlope = lineSlope
        self.lineIntercept = lineIntercept
        self.lineColor = lineColor
        self.showAnnotations = showAnnotations
        self.showStats = showStats
        self.pointColor = pointColor
        self.r2 = r2
    }

    /// The two ends of the line.
    private var trendRows: [PlotRow] {
        table.trendline(intercept: lineIntercept, slope: lineSlope).plotRows
    }

    /// The line, with the points above it.
    @ChartContentBuilder
    private var chartContent: some ChartContent {
        ForEach(trendRows) { row in
            LineMark(x: .value("X Axis", row.xDouble),
                     y: .value("Y Axis", row.y))
            .foregroundStyle(lineColor)
            .lineStyle(.init(dash: [5.0, 3.0]))
        }
        ForEach(table.plotRows) { row in
            PointMark(x: .value("X Axis", row.xDouble),
                      y: .value("Y Axis", row.y))
            .foregroundStyle(pointColor)
            .annotation(position: .topTrailing) {
                if showAnnotations, let label = row.label, !label.isEmpty {
                    Text(label).font(.caption2)
                }
            }
        }
    }

    /// The chart, with the fit's R² in a corner.
    public var body: some View {
        ZStack(alignment: .topLeading) {
            Chart { chartContent }
                .chartXAxisLabel(position: .bottom, alignment: .center) {
                    Text(xLabel).font(.title3)
                }
                .chartYAxisLabel(position: .trailing, alignment: .center) {
                    Text(yLabel).font(.title3)
                }

            if showStats {
                VStack(alignment: .leading, spacing: 2) {
                    Text("β = \(lineSlope, specifier: "%.4f")")
                        .font(.caption)
                    if let r2 {
                        Text("R² = \(r2, specifier: "%.4f")")
                            .font(.caption)
                    }
                }
                .padding(6)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6))
                .padding(8)
            }
        }
    }
}

// MARK: - Previews

#Preview {
    ScatterPlotWithTrendline(.sampleScatter,
                             xLabel: "X-Axis",
                             yLabel: "Y-Axis",
                             lineSlope: 5.0,
                             lineIntercept: 12.5,
                             showStats: true,
                             r2: 0.78)
    .padding()
}
