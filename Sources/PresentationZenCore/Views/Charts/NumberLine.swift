//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NumberLine.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.11.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI
import Charts

/// A one-dimensional strip plotting the `y` values along a single axis,
/// colored by the optional `series` role.
public struct NumberLine: View {
    /// The table plotted.
    var table: DataTable
    /// The left end of the line, with its margin.
    var minX: Double
    /// The right end of the line, with its margin.
    var maxX: Double

    /// Creates a number line.
    ///
    /// - Parameters:
    ///   - table: The table to plot; the `y`-role values are positioned along the strip
    ///     (colored by `series`, if bound).
    ///   - minX: The lower bound of the visible range, before a 10% padding margin is applied.
    ///   - maxX: The upper bound of the visible range, before a 10% padding margin is applied.
    public init(_ table: DataTable, minX: Double = -1.0, maxX: Double = 1.0) {
        self.table = table
        self.minX = (minX * 1.1)
        self.maxX = (maxX * 1.1)
    }

    /// The line of points, without axes.
    public var body: some View {
        Chart(table.plotRows) { row in
            PointMark(x: .value("Amount", row.y),
                      y: .value("Period", 0.0))
            .foregroundStyle(by: .value("Group", row.series ?? ""))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: 25)
        .fixedSize(horizontal: false, vertical: true)
        .chartXScale(domain: minX...maxX)
        .chartLegend(.hidden)
    }
}

// MARK: - Previews

#Preview {
    NumberLine(
        DataTable(numbers: ["value": (0 ..< 7).map { _ in Double.random(in: -1.0...1.0) }],
                  strings: ["category": ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh"]],
                  roles: [.y: "value", .series: "category"])
    )
    .padding()
}
