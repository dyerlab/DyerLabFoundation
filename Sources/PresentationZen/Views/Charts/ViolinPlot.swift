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
    public nonisolated static let violinLimit = PlotShape.mostViolins
    /// The most values in a group that are drawn as points.
    nonisolated static let pointLimit = 20
    /// Half the width of the widest part of a violin, where the groups are 1 apart.
    private static let halfWidth = 0.42

    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String

    /// The shape of each group.
    private let shapes: [PlotShape]
    /// Each group's values, if there are few enough to draw; otherwise empty.
    private let points: [[Double]]

    /// Creates a plot.
    ///
    /// - Parameters:
    ///   - table: A row for each value, with the group's name bound to `x` and the value to `y`.
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - shapes: The groups' shapes, if they are known (default `nil`, estimated from the values).
    public init(_ table: DataTable, xLabel: String = "", yLabel: String = "", shapes: [PlotShape]? = nil) {
        let values = ResultTable(table.figureColumns)
        let shapes = shapes ?? PlotShape.violins(of: values)
        self.shapes = shapes
        points = shapes.allSatisfy { $0.count <= Self.pointLimit } ? PlotShape.groups(of: values).map(\.values) : []
        self.xLabel = xLabel
        self.yLabel = yLabel
    }

    /// The chart.
    public var body: some View {
        let isRotated = shapes.count > PlotForm.horizontalLabelLimit
        Chart(Array(shapes.enumerated()), id: \.offset) { index, shape in
            if shapes.count > Self.violinLimit {
                box(shape, at: Double(index))
            } else {
                violin(shape, at: Double(index))
                if index < points.count { dots(points[index], at: Double(index)) }
            }
            PointMark(x: .value("Group", Double(index)), y: .value("Mean", shape.mean))
                .symbolSize(shapes.count > 20 ? 16 : 40)
                .foregroundStyle(Color.primary)
        }
        .chartXScale(domain: -0.5 ... Double(max(shapes.count, 1)) - 0.5)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: shapes.indices.map { Double($0) }) { _ in AxisTick(length: 4) }
            // A label is centered between two marks, so these are the edges between groups.
            AxisMarks(values: (0...shapes.count).map { Double($0) - 0.5 }) { value in
                AxisValueLabel(centered: true, collisionResolution: .disabled,
                               orientation: isRotated ? .verticalReversed : .horizontal) {
                    // The last edge has no group after it, but needs a label for the one before to be centered.
                    Text(value.index < shapes.count ? shapes[value.index].name : "")
                }
            }
        }
        .chartXAxisLabel(position: .bottom, alignment: .center) { Text(xLabel).font(.title3) }
        .chartYAxisLabel(position: .trailing, alignment: .center) { Text(yLabel).font(.title3) }
    }

    /// A group's shape, mirrored about its center and as wide at its widest as the others.
    @ChartContentBuilder
    private func violin(_ shape: PlotShape, at center: Double) -> some ChartContent {
        let widest = shape.densities.max() ?? 1
        // The shape can narrow to nothing between values; the line keeps it in one piece.
        RuleMark(x: .value("Group", center), yStart: .value("Lowest", shape.lowest),
                 yEnd: .value("Highest", shape.highest))
            .lineStyle(StrokeStyle(lineWidth: shape.count < PlotShape.fewestForViolin ? 0 : 1))
            .foregroundStyle(.blue.opacity(0.35))
        ForEach(Array(zip(shape.places, shape.densities)), id: \.0) { place, density in
            AreaMark(xStart: .value("Left", center - Self.halfWidth * density / widest),
                     xEnd: .value("Right", center + Self.halfWidth * density / widest),
                     y: .value("Value", place), series: .value("Group", shape.name))
                .foregroundStyle(.blue.opacity(0.35))
        }
    }

    /// A group's values as points, spread sideways so that they can be told apart.
    @ChartContentBuilder
    private func dots(_ values: [Double], at center: Double) -> some ChartContent {
        ForEach(Array(values.enumerated()), id: \.offset) { index, value in
            // The golden ratio spreads neighbors apart, the same way each time it is drawn.
            let shift = (Double(index) * 0.618034).truncatingRemainder(dividingBy: 1) - 0.5
            PointMark(x: .value("Group", center + shift * 0.3), y: .value("Value", value))
                .symbolSize(12)
                .foregroundStyle(.blue.opacity(0.7))
        }
    }

    /// A group as a box: the quartiles and median, with a line from the lowest value to the highest.
    @ChartContentBuilder
    private func box(_ shape: PlotShape, at center: Double) -> some ChartContent {
        let left = center - 0.35, right = center + 0.35
        RuleMark(x: .value("Group", center), yStart: .value("Lowest", shape.lowest),
                 yEnd: .value("Highest", shape.highest))
            .lineStyle(StrokeStyle(lineWidth: 1))
            .foregroundStyle(.secondary)
        RectangleMark(xStart: .value("Left", left), xEnd: .value("Right", right),
                      yStart: .value("25%", shape.lowerQuartile), yEnd: .value("75%", shape.upperQuartile))
            .foregroundStyle(.blue.opacity(0.35))
        RuleMark(xStart: .value("Left", left), xEnd: .value("Right", right), y: .value("Median", shape.median))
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
