//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ViolinPlot.swift
//  PresentationZen
//
//  The spread of the values in each group.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import DyerlabCore
import PresentationZenCore
import SwiftUI

/// The spread of many values in each of several groups, side by side.
///
/// Each group is a violin, whose width shows where its values are, with its mean as a dot. Few values are drawn as
/// points too, and fewer than five as points alone. Many groups are drawn as boxes, which stay readable when narrow.
public struct ViolinPlot: View {
    /// The most groups drawn as violins. More are drawn as boxes.
    public nonisolated static let violinLimit = 40
    /// The most values in a group that are drawn as points.
    nonisolated static let pointLimit = 20
    /// Half the width of the widest part of a violin, where the groups are 1 apart.
    private static let halfWidth = 0.42

    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String

    /// The groups, with the shape of each.
    private let groups: [ViolinGroup]

    /// Creates a plot.
    ///
    /// - Parameters:
    ///   - table: A row for each value, with the group's name bound to `x` and the value to `y`.
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    public init(_ table: DataTable, xLabel: String = "", yLabel: String = "") {
        groups = ViolinGroup.groups(in: table)
        self.xLabel = xLabel
        self.yLabel = yLabel
    }

    /// The chart.
    public var body: some View {
        let isRotated = groups.count > PlotForm.horizontalLabelLimit
        Chart(groups) { group in
            if groups.count > Self.violinLimit {
                box(group)
            } else {
                violin(group)
                if groups.allSatisfy({ $0.values.count <= Self.pointLimit }) { points(group) }
            }
            PointMark(x: .value("Group", Double(group.id)), y: .value("Mean", group.mean))
                .symbolSize(groups.count > 20 ? 16 : 40)
                .foregroundStyle(Color.primary)
        }
        .chartXScale(domain: -0.5 ... Double(max(groups.count, 1)) - 0.5)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: groups.map { Double($0.id) }) { _ in AxisTick(length: 4) }
            // A label is centered between two marks, so these are the edges between groups.
            AxisMarks(values: (0...groups.count).map { Double($0) - 0.5 }) { value in
                AxisValueLabel(centered: true, collisionResolution: .disabled,
                               orientation: isRotated ? .verticalReversed : .horizontal) {
                    // The last edge has no group after it, but needs a label for the one before to be centered.
                    Text(value.index < groups.count ? groups[value.index].name : "")
                }
            }
        }
        .chartXAxisLabel(position: .bottom, alignment: .center) { Text(xLabel).font(.title3) }
        .chartYAxisLabel(position: .trailing, alignment: .center) { Text(yLabel).font(.title3) }
    }

    /// A group's shape, mirrored about its center.
    @ChartContentBuilder
    private func violin(_ group: ViolinGroup) -> some ChartContent {
        // The shape can narrow to nothing between values; the line keeps it in one piece.
        RuleMark(x: .value("Group", Double(group.id)), yStart: .value("Lowest", group.values[0]),
                 yEnd: .value("Highest", group.values[group.values.count - 1]))
            .lineStyle(StrokeStyle(lineWidth: group.values.count < ViolinGroup.fewestForShape ? 0 : 1))
            .foregroundStyle(.blue.opacity(0.35))
        ForEach(group.outline(), id: \.y) { edge in
            AreaMark(xStart: .value("Left", Double(group.id) - Self.halfWidth * edge.width),
                     xEnd: .value("Right", Double(group.id) + Self.halfWidth * edge.width),
                     y: .value("Value", edge.y), series: .value("Group", group.name))
                .foregroundStyle(.blue.opacity(0.35))
        }
    }

    /// A group's values as points, spread sideways so that they can be told apart.
    @ChartContentBuilder
    private func points(_ group: ViolinGroup) -> some ChartContent {
        ForEach(Array(group.values.enumerated()), id: \.offset) { index, value in
            // The golden ratio spreads neighbors apart, the same way each time it is drawn.
            let shift = (Double(index) * 0.618034).truncatingRemainder(dividingBy: 1) - 0.5
            PointMark(x: .value("Group", Double(group.id) + shift * 0.3), y: .value("Value", value))
                .symbolSize(12)
                .foregroundStyle(.blue.opacity(0.7))
        }
    }

    /// A group as a box: the quartiles and median, with a line from the lowest value to the highest.
    @ChartContentBuilder
    private func box(_ group: ViolinGroup) -> some ChartContent {
        let center = Double(group.id), left = center - 0.35, right = center + 0.35
        RuleMark(x: .value("Group", center), yStart: .value("Lowest", group.values[0]),
                 yEnd: .value("Highest", group.values[group.values.count - 1]))
            .lineStyle(StrokeStyle(lineWidth: 1))
            .foregroundStyle(.secondary)
        RectangleMark(xStart: .value("Left", left), xEnd: .value("Right", right),
                      yStart: .value("25%", group.values.quantile(0.25)),
                      yEnd: .value("75%", group.values.quantile(0.75)))
            .foregroundStyle(.blue.opacity(0.35))
        RuleMark(xStart: .value("Left", left), xEnd: .value("Right", right),
                 y: .value("Median", group.values.quantile(0.5)))
            .lineStyle(StrokeStyle(lineWidth: 1.5))
            .foregroundStyle(.blue)
    }
}

// MARK: - Previews

#Preview {
    let rows = (0..<360).map { index in (group: "Pop \(index % 6 + 1)", value: 1.4 + 0.3 * sin(Double(index * index))) }
    ViolinPlot(DataTable(figureColumns: [
        FigureColumn(name: "population", role: .x, values: .text(rows.map(\.group))),
        FigureColumn(name: "Ae", role: .y, values: .numbers(rows.map(\.value))),
    ]) ?? DataTable(numbers: [:]), xLabel: "Population", yLabel: "Ae")
        .padding()
        .frame(width: 600, height: 360)
}
