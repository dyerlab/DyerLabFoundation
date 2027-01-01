//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StripPlot.swift
//  PresentationZenCore
//
//  For a handful to a few dozen values per group, showing every point says more than a box or bar: the reader sees
//  the spread and the sample size at once. Points in a group are spread evenly sideways, in table order, so equal
//  values don't hide each other. The x axis is numeric (group i sits at i) because Swift Charts' `position(by:)`
//  spreads points across the whole table rather than within each group.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// One dot per row in columns by group, with an optional mean or median mark per group.
///
/// Bind a categorical `x` role (the groups) and a quantitative `y` role (the values). Groups keep the order they
/// first appear in the table.
public struct StripPlot: View {
    /// The table to plot; bind categorical `x` and quantitative `y` roles.
    public var table: DataTable
    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String
    /// Colors by group; groups without one use `defaultColor`.
    public var groupColors: [String: Color]
    /// The color of a group with no entry in `groupColors`.
    public var defaultColor: Color
    /// The center marked for each group.
    public var summary: StripSummary
    /// Figure, compact or sparkline chrome.
    public var style: PlotStyle
    /// The y-axis range; `nil` fits the data.
    public var yDomain: ClosedRange<Double>?
    /// Formats y-axis values; `nil` uses the default labels.
    public var formatYAxis: ((Double) -> String)?
    /// The share of a group's column the points spread across, from 0 to 1.
    public var spread: Double

    /// Creates a strip plot.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind categorical `x` and quantitative `y` roles.
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - groupColors: Colors by group; groups without one use `defaultColor`.
    ///   - defaultColor: The color of a group with no entry in `groupColors`.
    ///   - summary: The center marked for each group.
    ///   - style: Figure, compact or sparkline chrome.
    ///   - yDomain: The y-axis range; `nil` fits the data.
    ///   - formatYAxis: Formats y-axis values; `nil` uses the default labels.
    ///   - spread: The share of a group's column the points spread across, from 0 to 1.
    public init(_ table: DataTable,
                xLabel: String = "",
                yLabel: String = "",
                groupColors: [String: Color] = [:],
                defaultColor: Color = .accentColor,
                summary: StripSummary = .mean,
                style: PlotStyle = .compact,
                yDomain: ClosedRange<Double>? = nil,
                formatYAxis: ((Double) -> String)? = nil,
                spread: Double = 0.5) {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.groupColors = groupColors
        self.defaultColor = defaultColor
        self.summary = summary
        self.style = style
        self.yDomain = yDomain
        self.formatYAxis = formatYAxis
        self.spread = min(max(spread, 0), 1)
    }

    /// The groups in the order they first appear.
    var groupOrder: [String] {
        var seen = Set<String>()
        return table.plotRows.compactMap { row in
            let group = groupName(row)
            return seen.insert(group).inserted ? group : nil
        }
    }

    /// Each row's place on the numeric x axis: its group's index, offset within the group's share of the column.
    var placements: [(row: PlotRow, x: Double)] {
        let order = groupOrder
        let rows = table.plotRows
        let counts = Dictionary(grouping: rows, by: groupName).mapValues(\.count)
        var seen: [String: Int] = [:]
        return rows.map { row in
            let group = groupName(row)
            let index = Double(order.firstIndex(of: group) ?? 0)
            let rank = seen[group, default: 0]
            seen[group] = rank + 1
            let count = counts[group] ?? 1
            let offset = count > 1 ? (Double(rank) / Double(count - 1) - 0.5) * spread : 0
            return (row, index + offset)
        }
    }

    /// Each group's summary value, in group order; groups with no summary are left out.
    var centers: [(group: String, value: Double)] {
        let rows = table.plotRows
        return groupOrder.compactMap { group in
            summary.value(of: rows.filter { groupName($0) == group }.map(\.y)).map { (group, $0) }
        }
    }

    /// The chart.
    public var body: some View {
        let order = groupOrder
        let chart = Chart {
            ForEach(placements, id: \.row.id) { placement in
                PointMark(x: .value("Group", placement.x), y: .value("Value", placement.row.y))
                    .foregroundStyle((groupColors[groupName(placement.row)] ?? defaultColor).opacity(0.75))
                    .symbolSize(60)
            }
            ForEach(centers, id: \.group) { center in
                let index = Double(order.firstIndex(of: center.group) ?? 0)
                RuleMark(xStart: .value("Group", index - spread * 0.6),
                         xEnd: .value("Group", index + spread * 0.6),
                         y: .value("Value", center.value))
                    .foregroundStyle(Color.primary)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        .chartXScale(domain: -0.5...(Double(max(order.count, 1)) - 0.5))
        .chartXAxis {
            AxisMarks(values: order.indices.map(Double.init)) { value in
                AxisValueLabel(anchor: .top) {
                    if let index = value.as(Double.self), order.indices.contains(Int(index)) {
                        Text(order[Int(index)])
                    }
                }
            }
        }
        styled(scaled(chart))
    }

    // MARK: - Chart modifiers

    /// Sets the y-axis's range and labels.
    @ViewBuilder
    private func scaled(_ chart: some View) -> some View {
        let ranged = Group {
            if let yDomain {
                chart.chartYScale(domain: yDomain)
            } else {
                chart
            }
        }
        ranged.chartYAxis {
            NumericAxisMarks.marks(domain: yDomain, format: formatYAxis)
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
        }
    }

    /// The name of the group a row is in.
    private func groupName(_ row: PlotRow) -> String {
        row.x.stringValue ?? row.xDouble.formatted()
    }
}

// MARK: - Previews

#Preview {
    let table = DataTable(numbers: ["damaged": [0.1, 0.25, 0.4, 0.15, 0.55, 0.6, 0.35, 0.7, 0.2]],
                          strings: ["sex": ["Female", "Female", "Female", "Female",
                                            "Male", "Male", "Male", "Male", "Unknown"]],
                          roles: [.x: "sex", .y: "damaged"])
    StripPlot(table,
              yLabel: "Leaves with herbivory",
              groupColors: ["Female": .red, "Male": .blue, "Unknown": .gray],
              yDomain: 0...1,
              formatYAxis: { $0.formatted(.percent.precision(.fractionLength(0))) })
        .frame(height: 260)
        .padding()
}
