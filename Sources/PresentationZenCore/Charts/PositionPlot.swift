//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PositionPlot.swift
//  PresentationZenCore
//
//  Values along a contig.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A point for each row at its position along a line, such as a contig, with the positions in bases, kb or Mb.
public struct PositionPlot: View {
    /// The values: a quantitative `x`, the position in bases, and a quantitative `y`.
    public var table: DataTable
    /// What the positions are along.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String

    /// Creates a plot.
    ///
    /// - Parameters:
    ///   - table: The values, with the positions, in bases, bound to `x` and the values to `y`.
    ///   - xLabel: What the positions are along; their unit is added.
    ///   - yLabel: The y-axis title.
    public init(_ table: DataTable, xLabel: String = "", yLabel: String = "") {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
    }

    /// The unit that suits the furthest position.
    ///
    /// - Parameter furthest: The furthest position, in bases.
    /// - Returns: The unit's name and its size in bases.
    static func unit(for furthest: Double) -> (name: String, bases: Double) {
        furthest >= 1e6 ? ("Mb", 1e6) : furthest >= 1e3 ? ("kb", 1e3) : ("bp", 1)
    }

    /// The chart.
    public var body: some View {
        let rows = table.plotRows.filter { $0.xDouble.isFinite && $0.y.isFinite }
        let first = rows.map(\.xDouble).min() ?? 0, last = rows.map(\.xDouble).max() ?? 0
        let unit = Self.unit(for: last), margin = max((last - first) * 0.01, 1)
        Chart {
            // One mark for all the points keeps thousands of loci quick to draw.
            PointPlot(rows, x: .value("Position", \.xDouble), y: .value("Value", \.y))
                .symbolSize(rows.count > 1000 ? 8 : rows.count > 200 ? 16 : 36)
                .foregroundStyle(.blue.opacity(rows.count > 200 ? 0.5 : 0.8))
        }
        .chartXScale(domain: first - margin ... last + margin)
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel { Text(((value.as(Double.self) ?? 0) / unit.bases).formatted()) }
            }
        }
        .chartXAxisLabel(position: .bottom, alignment: .center) {
            Text("\(xLabel) (\(unit.name))").font(.headline)
        }
        .chartYAxisLabel(position: .trailing, alignment: .center) { Text(yLabel).font(.title3) }
    }
}

// MARK: - Previews

#Preview {
    let positions = (0..<400).map { Double($0) * 21_000 }
    PositionPlot(DataTable(numbers: ["position": positions, "He": positions.map { 0.3 + 0.1 * sin($0 / 9e5) }],
                           roles: [.x: "position", .y: "He"]), xLabel: "Contig 1", yLabel: "He")
        .padding()
        .frame(width: 600, height: 320)
}
