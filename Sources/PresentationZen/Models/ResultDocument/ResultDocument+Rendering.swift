//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Rendering.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix
import SwiftUI

public extension ResultDocument {

    /// The result as Markdown.
    ///
    /// - Parameter rowLimit: The most rows of each table to write (default all).
    /// - Returns: The title, the request that made it, its parts, and the methods, results and notes.
    func markdown(rowLimit: Int = .max) -> String {
        var parts = ["## \(title)"]
        if !request.isEmpty { parts.append("**Request:** \(request)") }
        for block in blocks {
            switch block {
            case .text(let text): parts.append(text)
            case .table(let table): parts.append(table.markdown(limit: rowLimit))
            case .plot(let plot):
                parts.append(["*Plot:* \(plot.yLabel) by \(plot.xLabel).", plot.table.caption]
                    .filter { !$0.isEmpty }.joined(separator: " "))
            case .map(let map):
                parts.append("*Map:* \(map.places.count) places. \(map.caption)")
            case .network(let network):
                parts.append("*Plot:* a graph of \(network.nodes.count) nodes and \(network.edges.count) edges. "
                             + network.caption)
            case .permutations(let null): parts.append("*Plot:* the null distribution. \(null.summary)")
            case .pairwise(let scatter, let caption):
                let summary = "*Plot:* \(scatter.yLabel) against \(scatter.xLabel), \(scatter.points.count) pairs."
                parts.append([summary, caption]
                    .filter { !$0.isEmpty }.joined(separator: " "))
            }
        }
        if !methods.isEmpty { parts.append("**Methods.** \(methods)") }
        if !findings.isEmpty { parts.append("**Results.** \(findings)") }
        if !notes.isEmpty { parts.append("**Notes**\n\n" + notes.map { "- \($0)" }.joined(separator: "\n")) }
        return parts.joined(separator: "\n\n")
    }

    /// The result as JSON, with its values at full precision.
    ///
    /// - Parameter rowLimit: The most rows of each table to include (default all).
    /// - Returns: An object with `title`, `request`, `text`, `tables`, `plots`, `methods`, `results` and `notes`.
    func json(rowLimit: Int = .max) -> JSONValue {
        let plots: [JSONValue] = blocks.compactMap { block in
            switch block {
            case .plot(let plot):
                return .object(["x_label": .string(plot.xLabel), "y_label": .string(plot.yLabel),
                                "data": plot.table.json(limit: rowLimit)])
            case .map(let map):
                return .object(["x_label": .string("longitude"), "y_label": .string("latitude"),
                                "data": map.table.json(limit: rowLimit)])
            case .network(let network):
                return .object(["x_label": .string("layout x"), "y_label": .string("layout y"),
                                "data": network.table.json(limit: rowLimit)])
            case .permutations(let null):
                let values = ResultTable([FigureColumn(name: "permuted", values: .numbers(null.values))],
                                         caption: null.summary)
                return .object(["x_label": .string("Permuted \(null.statisticLabel)"), "y_label": .string("Count"),
                                "data": values.json(limit: rowLimit)])
            case .pairwise(let scatter, let caption):
                return .object(["x_label": .string(scatter.xLabel), "y_label": .string(scatter.yLabel),
                                "data": Self.table(of: scatter, caption: caption).json(limit: rowLimit)])
            default: return nil
            }
        }
        let texts: [JSONValue] = blocks.compactMap { if case .text(let text) = $0 { .string(text) } else { nil } }
        return .object(["title": .string(title), "request": .string(request), "text": .array(texts),
                        "tables": .array(tables.map { $0.json(limit: rowLimit) }), "plots": .array(plots),
                        "methods": .string(methods), "results": .string(findings),
                        "notes": .array(notes.map(JSONValue.string))])
    }

    /// Draws the result's plots.
    ///
    /// - Parameter format: The pictures' size and resolution.
    /// - Returns: One PNG per plot, in order; a plot that can't be drawn is left out.
    @MainActor
    func images(_ format: PlotImageFormat = PlotImageFormat(size: CGSize(width: 640, height: 426), scale: 2))
        -> [Data] {
        blocks.compactMap { block in
            switch block {
            case .plot(let plot):
                return DataTable(figureColumns: plot.table.columns).flatMap { table in
                    DataPlot(table, form: plot.form, xLabel: plot.xLabel, yLabel: plot.yLabel).pngData(format)
                }
            case .map(let map):
                return VStack(alignment: .leading) {
                    PlainMap(map: map)
                    MapSizeLegend(name: map.sizeName, scale: map.scale)
                }
                .pngData(format)
            case .network(let network):
                return ResultNetworkView(network, isPicture: true).padding(8).pngData(format)
            case .pairwise(let scatter, _): return PairwiseScatterPlot(scatter).pngData(format)
            case .permutations(let null):
                return NullDistributionView(null).padding().pngData(format)
            case .text, .table: return nil
            }
        }
    }

    /// The points of a pairwise plot as a table.
    private static func table(of scatter: PairwiseScatter, caption: String) -> ResultTable {
        let points = scatter.points
        return ResultTable([
            FigureColumn(name: "from", values: .text(points.map(\.from))),
            FigureColumn(name: "to", values: .text(points.map(\.to))),
            FigureColumn(name: "x", values: .numbers(points.map(\.x))),
            FigureColumn(name: "y", values: .numbers(points.map(\.y))),
        ], caption: caption)
    }
}
