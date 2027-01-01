//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ScatterPlot.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.02.10.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A quantitative x/y scatter plot.
///
/// Bind the `x` and `y` roles on the ``DataTable``. Binding a `series` role
/// colors points by group and shows a legend; binding a `label` role and
/// setting `showLabel` annotates each point. `showsFitLines` adds a dashed
/// least-squares line per series (one line without a series), spanning that
/// series' x range.
public struct ScatterPlot: View {
    /// The table to plot; bind quantitative `x`/`y` roles (and optionally `series`/`label`).
    public var table: DataTable
    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String
    /// Whether to annotate each point with its `label`-role value.
    public var showLabel: Bool
    /// The point color when no `series` role is bound.
    public var pointColor: Color
    /// Figure, compact or sparkline chrome.
    public var style: PlotStyle
    /// Explicit colors by series, which also fix the legend to the order series first appear; `nil` uses the
    /// default scale.
    public var seriesColors: [String: Color]?
    /// Whether to draw a least-squares line through each series' points.
    public var showsFitLines: Bool
    /// The fewest points a series needs for a fitted line.
    public var minimumFitPoints: Int
    /// The x-axis range; `nil` fits the data.
    public var xDomain: ClosedRange<Double>?
    /// The y-axis range; `nil` fits the data.
    public var yDomain: ClosedRange<Double>?
    /// Formats x-axis values; `nil` uses the default labels.
    public var formatXAxis: ((Double) -> String)?
    /// Formats y-axis values; `nil` uses the default labels.
    public var formatYAxis: ((Double) -> String)?

    /// Creates a scatter plot.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind quantitative `x`/`y` roles (and optionally
    ///     `series`/`label`).
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - showLabel: Whether to annotate each point with its `label`-role value.
    ///   - pointColor: The point color when no `series` role is bound.
    ///   - style: Figure, compact or sparkline chrome.
    ///   - seriesColors: Explicit colors by series; `nil` uses the default scale.
    ///   - showsFitLines: Whether to draw a least-squares line through each series' points.
    ///   - minimumFitPoints: The fewest points a series needs for a fitted line.
    ///   - xDomain: The x-axis range; `nil` fits the data.
    ///   - yDomain: The y-axis range; `nil` fits the data.
    ///   - formatXAxis: Formats x-axis values; `nil` uses the default labels.
    ///   - formatYAxis: Formats y-axis values; `nil` uses the default labels.
    public init(_ table: DataTable,
                xLabel: String,
                yLabel: String,
                showLabel: Bool = false,
                pointColor: Color = .blue,
                style: PlotStyle = .figure,
                seriesColors: [String: Color]? = nil,
                showsFitLines: Bool = false,
                minimumFitPoints: Int = 3,
                xDomain: ClosedRange<Double>? = nil,
                yDomain: ClosedRange<Double>? = nil,
                formatXAxis: ((Double) -> String)? = nil,
                formatYAxis: ((Double) -> String)? = nil) {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.showLabel = showLabel
        self.pointColor = pointColor
        self.style = style
        self.seriesColors = seriesColors
        self.showsFitLines = showsFitLines
        self.minimumFitPoints = minimumFitPoints
        self.xDomain = xDomain
        self.yDomain = yDomain
        self.formatXAxis = formatXAxis
        self.formatYAxis = formatYAxis
    }

    /// The series in the order they first appear.
    var seriesOrder: [String] {
        var seen = Set<String>()
        return table.plotRows.compactMap { row in
            let series = row.series ?? ""
            return seen.insert(series).inserted ? series : nil
        }
    }

    /// A least-squares line per series with enough points, in series order.
    var fits: [ScatterFit] {
        let rows = table.plotRows
        return seriesOrder.compactMap { series in
            let points = rows.filter { ($0.series ?? "") == series }.map { (x: $0.xDouble, y: $0.y) }
            return ScatterFit(series: series, points: points, minimumPoints: minimumFitPoints)
        }
    }

    /// The chart.
    public var body: some View {
        let chart = Chart {
            ForEach(table.plotRows) { row in
                PointMark(x: .value("X Value", row.xDouble),
                          y: .value("Y Value", row.y))
                .foregroundStyle(by: .value("Group", row.series ?? ""))
                .annotation {
                    if showLabel, style != .sparkline, let label = row.label, !label.isEmpty {
                        Text(label).font(.footnote)
                    }
                }
            }
            if showsFitLines {
                ForEach(fits, id: \.series) { fit in
                    ForEach([fit.minimumX, fit.maximumX], id: \.self) { x in
                        LineMark(x: .value("X Value", x),
                                 y: .value("Y Value", clampedY(fit.value(at: x))),
                                 series: .value("Fit", fit.series))
                        .foregroundStyle(by: .value("Group", fit.series))
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    }
                }
            }
        }
        styled(axes(colored(chart)))
    }

    // MARK: - Chart modifiers

    /// Colors the series.
    @ViewBuilder
    private func colored(_ chart: some View) -> some View {
        if let seriesColors {
            let order = seriesOrder
            chart
                .chartForegroundStyleScale(domain: order, range: order.map { seriesColors[$0] ?? pointColor })
                .chartLegend(order == [""] ? .hidden : .automatic)
        } else {
            chart.seriesStyle(hasSeries: table.column(for: .series) != nil, soloColor: pointColor)
        }
    }

    /// Sets the axes' ranges and labels.
    @ViewBuilder
    private func axes(_ chart: some View) -> some View {
        domains(chart)
            .chartXAxis { NumericAxisMarks.marks(domain: xDomain, format: formatXAxis) }
            .chartYAxis { NumericAxisMarks.marks(domain: yDomain, format: formatYAxis) }
    }

    /// Fixes the axis ranges that were given and leaves the others to Swift Charts, as before these options existed.
    @ViewBuilder
    private func domains(_ chart: some View) -> some View {
        switch (xDomain, yDomain) {
        case let (x?, y?): chart.chartXScale(domain: x).chartYScale(domain: y)
        case let (x?, nil): chart.chartXScale(domain: x)
        case let (nil, y?): chart.chartYScale(domain: y)
        case (nil, nil): chart
        }
    }

    /// Adds the axes' titles, or hides the axes, as the style asks.
    @ViewBuilder
    private func styled(_ chart: some View) -> some View {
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
                .chartLegend(.hidden)
        }
    }

    /// Keeps a fitted line inside a fixed y range, so it doesn't stretch the axis.
    private func clampedY(_ y: Double) -> Double {
        guard let yDomain else { return y }
        return min(max(y, yDomain.lowerBound), yDomain.upperBound)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        VStack(spacing: 25) {
            ScatterPlot(.sampleScatter, xLabel: "X-Axis", yLabel: "Y-Axis")

            ScatterPlot(.sampleScatter.label("label"),
                        xLabel: "X-Axis", yLabel: "Y-Axis", showLabel: true)

            ScatterPlot(.sampleScatter.series("group"),
                        xLabel: "X-Axis", yLabel: "Y-Axis")

            ScatterPlot(.sampleScatter.series("group"),
                        xLabel: "X-Axis", yLabel: "Y-Axis", style: .compact, showsFitLines: true)
        }
        .frame(minHeight: 700)
        .padding()
    }
}
