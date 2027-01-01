//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NamedPointPlot.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A scatter plot of named things, such as loci: pointing at one, or tapping it, gives its name and values.
///
/// It draws thousands of points quickly, in a color for each value of `series` if that is bound. Columns bound to
/// `lower` and `upper` are drawn as lines, for limits that change along `x`. For a fitted line, use ``ScatterPlot``.
public struct NamedPointPlot: View {
    /// The values: quantitative `x` and `y`, the names as `label`, and optionally `series`, `lower` and `upper`.
    public var table: DataTable
    /// The x-axis title.
    public var xLabel: String
    /// The y-axis title.
    public var yLabel: String

    /// Creates a plot.
    ///
    /// - Parameters:
    ///   - table: The values, with quantitative `x` and `y` and the names bound to `label`.
    ///   - xLabel: The x-axis title.
    ///   - yLabel: The y-axis title.
    public init(_ table: DataTable, xLabel: String = "", yLabel: String = "") {
        self.table = table
        self.xLabel = xLabel
        self.yLabel = yLabel
    }

    /// The chart.
    public var body: some View {
        let rows = table.plotRows.filter { $0.xDouble.isFinite && $0.y.isFinite }, kinds = PointKinds(rows)
        VStack(alignment: .leading, spacing: 8) {
            kinds.legend
            chart(rows, kinds)
        }
    }

    /// The limits, with the points above them.
    private func chart(_ rows: [PlotRow], _ kinds: PointKinds) -> some View {
        Chart {
            ForEach(limits) { limit in
                LineMark(x: .value("X Value", limit.x), y: .value("Y Value", limit.y),
                         series: .value("Limit", limit.name))
                    .foregroundStyle(.gray)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            ForEach(kinds.groups, id: \.name) { group in
                PointPlot(group.rows, x: .value("X Value", \.xDouble), y: .value("Y Value", \.y))
                    .symbolSize(group.rows.count > 1000 ? 12 : group.rows.count > 200 ? 20 : 40)
                    .foregroundStyle(group.color.opacity(group.rows.count > 200 ? 0.45 : 0.8))
            }
        }
        .chartXScale(domain: .automatic(includesZero: false))
        .chartYScale(domain: domain(of: rows))
        .chartXAxisLabel(position: .bottom, alignment: .center) { Text(xLabel).font(.title3) }
        .chartYAxisLabel(position: .trailing, alignment: .center) { Text(yLabel).font(.title3) }
        .chartOverlay { PointInspector(rows: rows, xLabel: xLabel, yLabel: yLabel, proxy: $0) }
    }

    /// The range of the points and the limits, with a little room.
    private func domain(of rows: [PlotRow]) -> ClosedRange<Double> {
        let values = rows.map(\.y) + limits.map(\.y)
        guard let low = values.min(), let high = values.max(), low < high else {
            return (values.first ?? 0) - 0.5...(values.first ?? 0) + 0.5
        }
        let margin = (high - low) * 0.05
        return low - margin...high + margin
    }

    // MARK: - Limits

    /// The most places at which a limit is drawn.
    private static let mostPlaces = 200

    /// One place on a limit.
    private struct Limit: Identifiable {
        /// The limit's name, which is its column's.
        let name: String
        /// Where it is on the x-axis.
        let x: Double
        /// The limit's value there.
        let y: Double

        /// The name and place together.
        var id: String { "\(name) \(x)" }
    }

    /// The limits to draw, at no more places than can be seen.
    private var limits: [Limit] {
        guard let xName = table.column(for: .x) else { return [] }
        let x = table.numericColumn(xName)
        return [DataColumnRole.lower, .upper].flatMap { role -> [Limit] in
            guard let name = table.column(for: role) else { return [] }
            var seen = Set<Double>()
            let places = zip(x, table.numericColumn(name)).compactMap { x, y -> Limit? in
                guard let x, let y, x.isFinite, y.isFinite, seen.insert(x).inserted else { return nil }
                return Limit(name: name, x: x, y: y)
            }.sorted { $0.x < $1.x }
            let step = max(places.count / Self.mostPlaces, 1)
            return places.indices.filter { $0 % step == 0 || $0 == places.count - 1 }.map { places[$0] }
        }
    }
}

// MARK: - Previews

#Preview {
    NamedPointPlot(.sampleScatter.label("label"), xLabel: "Observed heterozygosity", yLabel: "Inbreeding coefficient")
        .padding()
        .frame(width: 600, height: 400)
}
