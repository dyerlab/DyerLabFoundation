//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultGrid.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Values on a grid: a heatmap, a matrix of pairwise distances, or a map layer such as elevation.
///
/// A grid is never written as a table, since each cell would need a row with the names of both its sides.
public struct ResultGrid: Equatable, Sendable {

    /// What the rows and columns are.
    public enum Axes: Equatable, Sendable {
        /// Units with names, such as populations.
        case names(rows: [String], columns: [String])
        /// Cells of a map, with the northernmost row first.
        case map(RasterExtent, crs: CoordinateReferenceSystem)
    }

    /// The number of rows.
    public let rowCount: Int
    /// The number of columns.
    public let columnCount: Int
    /// The values, row by row; `nil` is a missing value.
    public let values: [Double?]
    /// What the rows and columns are.
    public let axes: Axes
    /// What the values are measured in, or `nil`.
    public var units: String?
    /// What the grid shows.
    public var caption: String

    /// Creates a grid of named rows and columns.
    ///
    /// - Parameters:
    ///   - rows: The rows' names.
    ///   - columns: The columns' names.
    ///   - values: The values, row by row.
    ///   - units: What they are measured in (default `nil`).
    ///   - caption: What the grid shows (default nothing).
    /// - Returns: `nil` if it is empty, or there isn't one value for each cell.
    public init?(rows: [String], columns: [String], values: [Double?], units: String? = nil, caption: String = "") {
        guard !values.isEmpty, values.count == rows.count * columns.count else { return nil }
        self.init(rowCount: rows.count, columnCount: columns.count, values: values,
                  axes: .names(rows: rows, columns: columns), units: units, caption: caption)
    }

    /// Creates a grid from a map layer.
    ///
    /// - Parameters:
    ///   - raster: The layer.
    ///   - units: What its values are measured in (default `nil`).
    ///   - caption: What the grid shows (default nothing).
    public init(_ raster: Raster, units: String? = nil, caption: String = "") {
        self.init(rowCount: raster.rows, columnCount: raster.cols,
                  values: raster.values.map { $0.isNaN ? nil : Double($0) },
                  axes: .map(raster.extent, crs: raster.crs), units: units, caption: caption)
    }

    /// Creates a grid from its parts.
    init(rowCount: Int, columnCount: Int, values: [Double?], axes: Axes, units: String?, caption: String) {
        self.rowCount = rowCount
        self.columnCount = columnCount
        self.values = values
        self.axes = axes
        self.units = units
        self.caption = caption
    }

    /// The lowest and highest values, or `nil` if there are none.
    public var range: ClosedRange<Double>? {
        let finite = values.compactMap { $0 }.filter(\.isFinite)
        guard let low = finite.min(), let high = finite.max() else { return nil }
        return low...high
    }

    /// The grid in words, for anything that can't draw it.
    public var summary: String {
        let size = "\(rowCount.reportText) by \(columnCount.reportText) values"
        guard let range else { return size + ", all missing." }
        let units = units.map { " " + $0 } ?? ""
        return size + ", from \(AnalysisReport.number(range.lowerBound)) to "
            + "\(AnalysisReport.number(range.upperBound))\(units)."
    }
}
