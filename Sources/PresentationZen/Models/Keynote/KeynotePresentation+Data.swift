//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KeynotePresentation+Data.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

/// How tables and charts are written in Apple's format.
extension KeynotePresentation {

    /// A table that can be edited in Keynote.
    ///
    /// - Parameters:
    ///   - table: The table.
    ///   - room: The space for it.
    ///   - description: What VoiceOver reads for it.
    /// - Returns: The table, as JSON.
    static func table(_ table: ResultTable, in room: CGRect, description: String) -> [String: JSONValue] {
        let columns = zip(table.columns, table.cells).map { [$0.name] + $1 }, count = table.rowCount + 1
        let height = min(room.height / Double(count), room.height / 10)
        let style = { (isNumber: Bool, isHeader: Bool) -> JSONValue in
            .object(object("paragraph-properties", [
                "alignment": .string(isNumber ? "right" : "left"),
                "character_properties": .object(object("character-properties", [
                    "font_size": .number(min(28, height * 0.5)), "bold": .bool(isHeader),
                ])),
            ]))
        }
        let areNumbers = table.columns.map { if case .numbers = $0.values { true } else { false } }
        // A column is as wide as its longest text, in proportion.
        let lengths = columns.map { Double(min(40, $0.map(\.count).max() ?? 0) + 3) }, total = lengths.reduce(0, +)
        return object("table", [
            "geometry": geometry(CGRect(origin: room.origin,
                                        size: CGSize(width: room.width, height: height * Double(count)))),
            "description": .string(description),
            "number_of_columns": .integer(columns.count), "number_of_rows": .integer(count),
            "number_of_header_rows": .integer(1), "number_of_header_columns": .integer(0),
            "default_row_height": .number(height),
            "column_headers": .array(columns.indices.map { index in
                .object(object("table.column-header", [
                    "title": .string(columns[index][0]), "text_properties": style(areNumbers[index], false),
                    "column_width": .number(room.width * lengths[index] / total),
                ]))
            }),
            "content": .array((0..<count).map { row in
                .object(object("table.row", ["row_index": .integer(row), "cells": .array(columns.indices.map { index in
                    .object(object("table.cell", ["column_index": .integer(index), 
                                                  "text_properties": style(areNumbers[index], row == 0),
                                                  "value": .string(columns[index][row])]))
                })]))
            }),
        ])
    }

    /// A bar chart or scatter plot that can be edited in Keynote.
    ///
    /// - Parameters:
    ///   - plot: The plot, which ``canChart(_:)`` allows.
    ///   - room: The space for it.
    ///   - description: What VoiceOver reads for it.
    /// - Returns: The chart, as JSON.
    static func chart(_ plot: ResultPlot, in room: CGRect, description: String) -> [String: JSONValue] {
        let y = plot.table.columns.first { $0.role == .y }?.numbers ?? []
        let x = plot.table.columns.first { $0.role == .x }
        func axis(_ type: String, _ title: String, _ others: [String: JSONValue] = [:]) -> JSONValue {
            .object(object(type, others.merging(["title": .string(title), "show_title": .bool(!title.isEmpty)]) { $1 }))
        }
        func rows(_ values: [[Double?]]) -> JSONValue {
            .array(values.map { row in .object(object("chart-data.chart-data-row", ["values": .array(row.map { value in
                value.map { .object(["number": .number($0)]) } ?? .string("empty")
            })])) })
        }
        let isScatter = plot.form == .scatter
        let names = isScatter ? y.indices.map { "\($0 + 1)" } : (x?.texts ?? []).map { $0 ?? "" }
        let values = isScatter ? zip(x?.numbers ?? [], y).map { [$0, $1] } : y.map { [$0] }
        let spacing: [String: JSONValue] = [
            "label_spacing": .string("show_all"),
            "labels_orientation": .string(names.count > PlotForm.horizontalLabelLimit
                ? "right_diagonal" : "horizontal"),
        ]
        let chart: [String: JSONValue] = [
            // Keynote writes the axes outside the chart's frame.
            "geometry": geometry(CGRect(x: room.minX + room.width * 0.06, y: room.minY + room.height * 0.03,
                                        width: room.width * 0.92, height: room.height * 0.77)),
            "description": .string(description), "show_legend": .bool(false),
            "data": .object(object("chart-data", [
                "chart_data_source": .string("chart_data_grid"), "plot_direction": .string("columns_as_series"),
                "column_labels": .array((isScatter ? [plot.xLabel, plot.yLabel] : [plot.yLabel]).map(JSONValue.string)),
                "row_labels": .array(names.map(JSONValue.string)), "rows": rows(values),
            ])),
            isScatter ? "value_axis_x" : "category_axis": isScatter ? axis("chart-value-axis", plot.xLabel)
                : axis("chart-category-axis", plot.xLabel, spacing),
            isScatter ? "value_axis_y" : "value_axis": axis("chart-value-axis", plot.yLabel),
        ]
        return object("chart", [
            isScatter ? "scatter" : "column": .object(object(isScatter ? "scatter-chart" : "column-chart", chart)),
        ])
    }

    /// Whether Keynote can draw a plot with nothing lost. It has no fitted lines, limits or names of series, so plots
    /// with those are pictures.
    ///
    /// - Parameter plot: The plot.
    /// - Returns: `true` for bars, and for a scatter plot of points alone.
    static func canChart(_ plot: ResultPlot) -> Bool {
        let roles = plot.table.columns.compactMap(\.role), y = plot.table.columns.first { $0.role == .y }
        guard roles.contains(.x), plot.lines.isEmpty, plot.table.rowCount > 0,
              y?.numbers.allSatisfy({ $0?.isFinite ?? true }) == true else { return false }
        switch plot.form {
        case .bars: return roles.count == 2 && plot.table.rowCount <= 40
        case .scatter:
            let x = plot.table.columns.first { $0.role == .x }?.numbers ?? []
            return Set(roles).isSubset(of: [.x, .y]) && !x.isEmpty && x.allSatisfy { $0?.isFinite == true }
        default: return false
        }
    }
}
