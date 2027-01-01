//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PiePlot.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.02.17.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI
import Charts

/// A pie/donut chart. The `y` role is each slice's magnitude; the `label` role
/// names the slice (and drives the color scale).
public struct PiePlot: View {
    /// The table to plot; bind slice magnitude to `y` and slice name to both `x` and `label` (rows need an `x`).
    public var table: DataTable
    /// An optional title drawn at the chart's center.
    public var title: String
    /// The donut hole's radius, as a fraction of the outer radius (`0` for a full pie).
    public var innerRadius: Double
    /// Whether to draw a legend mapping slice names to colors.
    public var showLegend: Bool
    /// Whether to annotate each slice with its formatted value.
    public var showValues: Bool
    /// The `String(format:)` pattern used for `showValues` annotations.
    public var valueFormat: String
    /// An optional explicit slice-name-to-color mapping; slices without an entry fall back to the chart's default
    /// color scale.
    public var colors: [String: Color]?
    /// Whether to write each slice's name or value on it; turn off when a table beside the chart names them.
    public var showsSliceLabels: Bool
    /// Figure, compact or sparkline chrome; a sparkline draws the slices alone, with no legend or slice text.
    public var style: PlotStyle
    /// The order of slice names in the legend and color scale.
    public var sliceOrder: PieSliceOrder
    /// The color of the text written on slices; `nil` uses the secondary style.
    public var sliceTextColor: Color?
    /// The gap between slices, in points.
    public var angularInset: Double
    /// The font of the title drawn at the chart's center.
    public var titleFont: Font

    /// Creates a pie/donut chart.
    ///
    /// - Parameters:
    ///   - table: The table to plot; bind slice magnitude to `y` and slice name to both `x` and
    ///     `label` (rows need an `x`).
    ///   - title: An optional title drawn at the chart's center.
    ///   - innerRadius: The donut hole's radius, as a fraction of the outer radius (`0` for a
    ///     full pie).
    ///   - showLegend: Whether to draw a legend mapping slice names to colors.
    ///   - showValues: Whether to annotate each slice with its formatted value.
    ///   - valueFormat: The `String(format:)` pattern used for `showValues` annotations.
    ///   - colors: An optional explicit slice-name-to-color mapping; slices without an entry
    ///     fall back to the chart's default color scale.
    ///   - showsSliceLabels: Whether to write each slice's name or value on it.
    ///   - style: Figure, compact or sparkline chrome; a sparkline draws the slices alone.
    ///   - sliceOrder: The order of slice names in the legend and color scale.
    ///   - sliceTextColor: The color of the text written on slices; `nil` uses the secondary style.
    ///   - angularInset: The gap between slices, in points.
    ///   - titleFont: The font of the title drawn at the chart's center.
    public init(_ table: DataTable,
                title: String = "",
                innerRadius: Double = 0.25,
                showLegend: Bool = false,
                showValues: Bool = false,
                valueFormat: String = "%.1f",
                colors: [String: Color]? = nil,
                showsSliceLabels: Bool = true,
                style: PlotStyle = .figure,
                sliceOrder: PieSliceOrder = .alphabetical,
                sliceTextColor: Color? = nil,
                angularInset: Double = 1.5,
                titleFont: Font = .title2) {
        self.table = table
        self.title = title
        self.innerRadius = innerRadius
        self.showLegend = showLegend
        self.showValues = showValues
        self.valueFormat = valueFormat
        self.colors = colors
        self.showsSliceLabels = showsSliceLabels
        self.style = style
        self.sliceOrder = sliceOrder
        self.sliceTextColor = sliceTextColor
        self.angularInset = angularInset
        self.titleFont = titleFont
    }

    /// The slice names in legend and color-scale order: those given colors, plus any table slices without one.
    ///
    /// - Parameter colors: The explicit slice-name-to-color mapping.
    /// - Returns: The names in ``sliceOrder``.
    func colorDomain(for colors: [String: Color]) -> [String] {
        switch sliceOrder {
        case .alphabetical:
            return colors.keys.sorted()
        case .table:
            var seen = Set<String>()
            let inTable = table.plotRows.compactMap(\.label).filter { seen.insert($0).inserted }
            return inTable + colors.keys.filter { !seen.contains($0) }.sorted()
        }
    }

    /// The chart, with its title in the middle.
    public var body: some View {
        ZStack {
            chartView
            if !title.isEmpty {
                Text(title)
                    .font(titleFont)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
    }

    /// The slices.
    @ViewBuilder
    private var chartView: some View {
        let chart = Chart(table.plotRows) { row in
            SectorMark(angle: .value(Text(verbatim: row.label ?? ""), row.y),
                       innerRadius: .ratio(innerRadius),
                       angularInset: angularInset)
            .cornerRadius(3)
            .foregroundStyle(by: .value(Text(verbatim: row.label ?? ""), row.label ?? ""))
            .annotation(position: .overlay) {
                if showsSliceLabels, style != .sparkline, row.y != 0.0 {
                    if showValues {
                        sliceText(String(format: valueFormat, row.y))
                    } else {
                        sliceText(row.label ?? "")
                    }
                }
            }
        }
        .chartLegend(showLegend && style != .sparkline ? .visible : .hidden)

        if let colors {
            let domain = colorDomain(for: colors)
            chart.chartForegroundStyleScale(domain: domain, range: domain.map { colors[$0] ?? .gray })
        } else {
            chart
        }
    }

    /// The text on a slice, in the color set for it if there is one.
    @ViewBuilder
    private func sliceText(_ text: String) -> some View {
        if let sliceTextColor {
            Text(verbatim: text)
                .fontWeight(.semibold)
                .foregroundStyle(sliceTextColor)
        } else {
            Text(verbatim: text)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Previews

#Preview {
    PiePlot(DataTable(numbers: ["count": [30, 20, 15, 35]],
                      strings: ["name": ["Alpha", "Beta", "Gamma", "Delta"]],
                      roles: [.x: "name", .y: "count", .label: "name"]),
            title: "Shares",
            showLegend: true,
            showValues: true,
            valueFormat: "%.0f")
    .padding()
}

#Preview("Table Order, White Values") {
    PiePlot(DataTable(numbers: ["leaves": [12, 5, 3, 2]],
                      strings: ["category": ["No herbivory", "Miner", "Chewing", "Multiple damage"]],
                      roles: [.x: "category", .y: "leaves", .label: "category"]),
            innerRadius: 0.45,
            showLegend: true,
            showValues: true,
            valueFormat: "%.0f",
            colors: ["No herbivory": .green, "Miner": .orange, "Chewing": .brown, "Multiple damage": .red],
            sliceOrder: .table,
            sliceTextColor: .white)
    .frame(height: 240)
    .padding()
}

#Preview("Sparkline Donut") {
    PiePlot(DataTable(numbers: ["leaves": [12, 5, 3]],
                      strings: ["category": ["No herbivory", "Miner", "Chewing"]],
                      roles: [.x: "category", .y: "leaves", .label: "category"]),
            title: "40%",
            innerRadius: 0.6,
            colors: ["No herbivory": .green, "Miner": .orange, "Chewing": .brown],
            style: .sparkline,
            sliceOrder: .table,
            angularInset: 1,
            titleFont: .title3.bold().monospacedDigit())
    .frame(width: 120, height: 120)
    .padding()
}
