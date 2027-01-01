//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BarPlot.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.02.10.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A categorical bar chart. Bind a categorical `x` role and a quantitative `y`
/// role; a `series` role splits bars by color and a `label` role annotates
/// them.
public struct BarPlot: View {
    /// The table to plot; bind categorical `x` and quantitative `y` roles (and optionally `series`/`label`).
    public var table: DataTable
    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String
    /// Whether to annotate each bar with its `label`-role value, when present.
    public var showLabel: Bool
    /// Whether to annotate each bar with its formatted `y` value (ignored when `showLabel` shows a real label).
    public var showValues: Bool
    /// The `String(format:)` pattern used for `showValues` annotations.
    public var valueFormat: String
    /// Whether to rotate x-axis category labels vertically, for long names.
    public var rotateLabels: Bool
    /// The bar fill color when no `series` role is bound.
    public var barColor: Color
    /// Figure or compact chrome.
    public var style: PlotStyle
    /// The bars' corner radius.
    public var cornerRadius: CGFloat
    /// Whether `showValues` skips bars whose value is zero.
    public var hidesZeroValues: Bool

    /// Creates a bar plot.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind categorical `x` and quantitative `y` roles (and
    ///     optionally `series`/`label`).
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - showLabel: Whether to annotate each bar with its `label`-role value, when present.
    ///   - showValues: Whether to annotate each bar with its formatted `y` value (ignored when
    ///     `showLabel` shows a real label).
    ///   - valueFormat: The `String(format:)` pattern used for `showValues` annotations.
    ///   - rotateLabels: Whether to rotate x-axis category labels vertically, for long names.
    ///   - barColor: The bar fill color when no `series` role is bound.
    ///   - style: Figure or compact chrome; compact charts show only the axis titles given.
    ///   - cornerRadius: The bars' corner radius.
    ///   - hidesZeroValues: Whether `showValues` skips bars whose value is zero.
    public init(_ table: DataTable,
                xLabel: String = "Categories",
                yLabel: String = "Value",
                showLabel: Bool = false,
                showValues: Bool = false,
                valueFormat: String = "%.0f",
                rotateLabels: Bool = false,
                barColor: Color = .blue,
                style: PlotStyle = .figure,
                cornerRadius: CGFloat = 0,
                hidesZeroValues: Bool = false) {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.showLabel = showLabel
        self.showValues = showValues
        self.valueFormat = valueFormat
        self.rotateLabels = rotateLabels
        self.barColor = barColor
        self.style = style
        self.cornerRadius = cornerRadius
        self.hidesZeroValues = hidesZeroValues
    }

    /// Renders the x value as a category string regardless of column kind.
    private func category(for row: PlotRow) -> String {
        row.x.stringValue ?? String(format: "%.0f", row.xDouble)
    }

    /// The chart.
    public var body: some View {
        let chart = Chart(table.plotRows) { row in
            BarMark(x: .value("Category", category(for: row)),
                    y: .value("Value", row.y))
            .foregroundStyle(by: .value("Group", row.series ?? ""))
            .cornerRadius(cornerRadius)
            .annotation(position: .top) {
                if showLabel, let label = row.label, !label.isEmpty {
                    Text(label).font(.footnote)
                } else if showValues, style != .sparkline, !(hidesZeroValues && row.y == 0) {
                    Text(String(format: valueFormat, row.y))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(style == .compact ? .secondary : .primary)
                }
            }
        }
        .seriesStyle(hasSeries: table.column(for: .series) != nil, soloColor: barColor)
        .chartXAxis {
            if rotateLabels {
                AxisMarks { _ in
                    AxisValueLabel(orientation: .verticalReversed)
                    AxisGridLine()
                    AxisTick()
                }
            } else if style == .compact {
                AxisMarks { _ in AxisValueLabel() }
            } else {
                AxisMarks()
            }
        }

        switch style {
        case .figure:
            chart
                .chartXAxisLabel(position: .bottom, alignment: .center) {
                    Text(xLabel).font(.title3)
                }
                .chartYAxisLabel(position: .trailing, alignment: .center) {
                    Text(yLabel).font(.title3)
                }
        case .compact:
            chart.compactAxisTitles(x: xLabel, y: yLabel)
        case .sparkline:
            chart
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
        }
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: 25) {
        BarPlot(.sampleBars, xLabel: "Categories", yLabel: "Value", showValues: true)

        BarPlot(.sampleBars.series("group"), xLabel: "Categories", yLabel: "Value")

        BarPlot(.sampleBars, xLabel: "Category", yLabel: "", showValues: true, barColor: .accentColor,
                style: .compact, cornerRadius: 3)
            .frame(height: 180)
    }
    .frame(minHeight: 600)
    .padding()
}
