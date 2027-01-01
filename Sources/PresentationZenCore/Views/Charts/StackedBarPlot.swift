//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StackedBarPlot.swift
//  PresentationZenCore
//
//  Composition charts: how each group splits among categories, such as the herbivory categories of a sex's leaves
//  or the land-cover classes around a site. Bars and segments keep table order because both usually have a meaning
//  the caller chose (sorted along a gradient, or in a protocol's order), which alphabetical order would destroy.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// Horizontal stacked bars: one bar per `x` value, split into one segment per `series` value.
///
/// Bind a categorical `x` role (the bars), a quantitative `y` role (each segment's amount) and a `series` role (the
/// segments). Bars and segments keep the order they first appear in the table. By default each bar is scaled to
/// 100%, so bars of different totals compare as shares.
///
/// - ``PlotStyle/sparkline`` draws the bars alone, filling the frame, for a single bar inside a row.
/// - ``PlotStyle/compact`` draws one row per bar, its name at the leading edge and the bar ``barHeight`` tall;
///   the plot sizes itself, so give it a width only.
/// - ``PlotStyle/figure`` is ``PlotStyle/compact`` with larger names.
public struct StackedBarPlot: View {
    /// The table to plot; bind categorical `x`, quantitative `y` and `series` roles.
    public var table: DataTable
    /// Colors by series; series without one use `defaultColor`.
    public var seriesColors: [String: Color]
    /// The color of a series with no entry in `seriesColors`.
    public var defaultColor: Color
    /// Whether each bar is scaled to 100%; `false` stacks the raw amounts.
    public var isNormalized: Bool
    /// Sparkline, compact or figure chrome.
    public var style: PlotStyle
    /// Whether to draw a legend of the series present below the bars.
    public var showsLegend: Bool
    /// The corner radius of the bars' ends.
    public var cornerRadius: Double
    /// The height of each bar in the compact and figure styles.
    public var barHeight: CGFloat

    /// Creates a stacked bar plot.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind categorical `x`, quantitative `y` and `series` roles.
    ///   - seriesColors: Colors by series; series without one use `defaultColor`.
    ///   - defaultColor: The color of a series with no entry in `seriesColors`.
    ///   - isNormalized: Whether each bar is scaled to 100%; `false` stacks the raw amounts.
    ///   - style: Sparkline, compact or figure chrome.
    ///   - showsLegend: Whether to draw a legend of the series present below the bars.
    ///   - cornerRadius: The corner radius of the bars' ends.
    ///   - barHeight: The height of each bar in the compact and figure styles.
    public init(_ table: DataTable,
                seriesColors: [String: Color] = [:],
                defaultColor: Color = .gray,
                isNormalized: Bool = true,
                style: PlotStyle = .compact,
                showsLegend: Bool = false,
                cornerRadius: Double = 6,
                barHeight: CGFloat = 16) {
        self.table = table
        self.seriesColors = seriesColors
        self.defaultColor = defaultColor
        self.isNormalized = isNormalized
        self.style = style
        self.showsLegend = showsLegend
        self.cornerRadius = cornerRadius
        self.barHeight = barHeight
    }

    /// The bar names in the order they first appear.
    var barOrder: [String] {
        var seen = Set<String>()
        return table.plotRows.compactMap { row in
            let bar = barName(row)
            return seen.insert(bar).inserted ? bar : nil
        }
    }

    /// The series in the order they first appear.
    var seriesOrder: [String] {
        var seen = Set<String>()
        return table.plotRows.compactMap { row in
            let series = row.series ?? ""
            return seen.insert(series).inserted ? series : nil
        }
    }

    /// The series with a positive amount in some bar, in series order, for the legend.
    var legendSeries: [String] {
        let present = Set(table.plotRows.filter { $0.y > 0 }.map { $0.series ?? "" })
        return seriesOrder.filter(present.contains)
    }

    /// The chart, with its legend.
    public var body: some View {
        if showsLegend {
            VStack(alignment: .leading, spacing: 8) {
                chart
                legend
            }
        } else {
            chart
        }
    }

    /// The bars, with axes unless the style leaves them out.
    @ViewBuilder
    private var chart: some View {
        switch style {
        case .sparkline:
            bars(table.plotRows)
        case .compact, .figure:
            let rows = table.plotRows
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                ForEach(barOrder, id: \.self) { bar in
                    GridRow {
                        Text(bar)
                            .font(style == .figure ? .subheadline : .caption)
                            .monospacedDigit()
                            .lineLimit(1)
                        bars(rows.filter { barName($0) == bar })
                            .frame(height: barHeight)
                    }
                }
            }
        }
    }

    /// The rows' segments as one or more bars with no axes; rows of different bars stack on separate bars.
    private func bars(_ rows: [PlotRow]) -> some View {
        let order = seriesOrder
        return Chart(rows) { row in
            BarMark(x: .value("Amount", row.y),
                    y: .value("Bar", barName(row)),
                    stacking: isNormalized ? .normalized : .standard)
            .foregroundStyle(by: .value("Series", row.series ?? ""))
        }
        .chartForegroundStyleScale(domain: order, range: order.map { seriesColors[$0] ?? defaultColor })
        .chartLegend(.hidden)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .clipShape(.rect(cornerRadius: cornerRadius))
    }

    /// The series' names and colors.
    private var legend: some View {
        WrappingHStack(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
            ForEach(legendSeries, id: \.self) { series in
                Label {
                    Text(series)
                } icon: {
                    Circle()
                        .fill(seriesColors[series] ?? defaultColor)
                        .frame(width: 10, height: 10)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    /// The name of the bar a row is in.
    private func barName(_ row: PlotRow) -> String {
        row.x.stringValue ?? row.xDouble.formatted()
    }
}

// MARK: - Previews

#Preview("Bars by Group") {
    let table = DataTable(numbers: ["leaves": [12, 5, 3, 4, 8, 6]],
                          strings: ["sex": ["Female", "Female", "Female", "Male", "Male", "Male"],
                                    "category": ["None", "Miner", "Chewing", "None", "Miner", "Chewing"]],
                          roles: [.x: "sex", .y: "leaves", .series: "category"])
    StackedBarPlot(table,
                   seriesColors: ["None": .green, "Miner": .orange, "Chewing": .brown],
                   showsLegend: true,
                   barHeight: 20)
        .padding()
}

#Preview("Sparkline Bar") {
    let table = DataTable(numbers: ["share": [0.62, 0.21, 0.12, 0.05]],
                          strings: ["site": ["A", "A", "A", "A"],
                                    "cover": ["Forest", "Developed", "Pasture", "Water"]],
                          roles: [.x: "site", .y: "share", .series: "cover"])
    StackedBarPlot(table,
                   seriesColors: ["Forest": .green, "Developed": .red, "Pasture": .yellow, "Water": .blue],
                   style: .sparkline)
        .frame(height: 24)
        .padding()
}
