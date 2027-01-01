//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BoxPlot.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2024.04.04.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A box-style summary plot: one box per category showing ±1σ and ±2σ around
/// the median. Bind a categorical `x` role and a quantitative `y` role; the
/// per-category statistics come from ``DataTable/boxSummary()``.
public struct BoxPlot: View {
    /// The boxes, in order of category.
    var boxes: [BoxSummary]
    /// The x-axis title.
    var xLabel: String
    /// The y-axis title.
    var yLabel: String
    /// Half the thickness of the median's band, in units of y.
    var medianHeight: Double

    /// Creates a box plot.
    ///
    /// - Parameters:
    ///   - table: The table to summarize; bind categorical `x` and quantitative `y` roles.
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    ///   - medianHeight: Half-thickness (in `y` units) of the median band drawn at the
    ///     center of each box.
    public init(_ table: DataTable,
                xLabel: String,
                yLabel: String,
                medianHeight: Double = 0.5) {
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.boxes = table.boxSummary().sorted(by: { $0.category < $1.category })
        self.medianHeight = medianHeight
    }

    /// The chart.
    public var body: some View {
        Chart(boxes) { item in
            // The ±2σ whisker.
            BarMark(x: .value("Category", item.category),
                    yStart: .value("BoxBottom", item.median - 2.0 * item.sd),
                    yEnd: .value("BoxTop", item.median + 2.0 * item.sd),
                    width: .fixed(3.0))
            .foregroundStyle(Color.secondary.opacity(0.75))

            // The ±1σ box.
            BarMark(x: .value("Category", item.category),
                    yStart: .value("BoxBottom", item.median - item.sd),
                    yEnd: .value("BoxTop", item.median + item.sd))

            // The median band.
            BarMark(x: .value("Category", item.category),
                    yStart: .value("BoxBottom", item.median - medianHeight),
                    yEnd: .value("BoxTop", item.median + medianHeight))
            .foregroundStyle(Color.secondary.opacity(0.75))
        }
        .chartXAxisLabel(position: .bottom, alignment: .center) {
            Text(xLabel).font(.title3)
        }
        .chartYAxisLabel(position: .trailing, alignment: .center) {
            Text(yLabel).font(.title3)
        }
    }
}

// MARK: - Previews

#Preview {
    BoxPlot(
        DataTable(numbers: ["value": [10, 12, 14, 9, 40, 44, 38, 42, 22, 25, 20, 28]],
                  strings: ["category": ["A", "A", "A", "A", "B", "B", "B", "B", "C", "C", "C", "C"]],
                  roles: [.x: "category", .y: "value"]),
        xLabel: "Categories",
        yLabel: "Values"
    )
    .padding()
}
