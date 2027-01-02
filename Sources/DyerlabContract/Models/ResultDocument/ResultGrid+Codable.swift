//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultGrid+Codable.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// The JSON of a grid: `row_count`, `column_count`, the `values` row by row, and either `rows` and `columns` (names) or
/// `extent` (west, east, south, north) and `crs`, as a raster has in a project file.
extension ResultGrid: Codable {

    /// The names of the JSON fields, which are part of the file format.
    private enum Key: String, CodingKey {
        /// The fields stored under their own names.
        case type, values, rows, columns, extent, crs, units, caption
        /// The fields whose names in the file are in snake_case.
        case rowCount = "row_count", columnCount = "column_count"
    }

    /// Reads a grid.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` if a field is missing, or there isn't one value for each cell.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        func corrupt(_ key: Key, _ reason: String) -> DecodingError {
            DecodingError.dataCorruptedError(forKey: key, in: container, debugDescription: reason)
        }
        let rowCount = try container.decode(Int.self, forKey: .rowCount)
        let columnCount = try container.decode(Int.self, forKey: .columnCount)
        guard case .numbers(let values) = try FigureColumn.Values(from: container.superDecoder(forKey: .values),
                                                                  kind: "number"),
              rowCount > 0, columnCount > 0, values.count == rowCount * columnCount else {
            throw corrupt(.values, "The grid doesn’t have one value for each cell.")
        }
        let axes: Axes
        if let rows = try container.decodeIfPresent([String].self, forKey: .rows) {
            let columns = try container.decode([String].self, forKey: .columns)
            guard rows.count == rowCount, columns.count == columnCount else {
                throw corrupt(.rows, "The grid’s names don’t match its size.")
            }
            axes = .names(rows: rows, columns: columns)
        } else {
            let edges = try container.decode([Double].self, forKey: .extent)
            guard edges.count == 4,
                  let extent = RasterExtent(west: edges[0], east: edges[1], south: edges[2], north: edges[3]),
                  let crs = CoordinateReferenceSystem(definition: try container.decode(String.self, forKey: .crs))
            else { throw corrupt(.extent, "The grid’s place on the map can’t be read.") }
            axes = .map(extent, crs: crs)
        }
        self.init(rowCount: rowCount, columnCount: columnCount, values: values, axes: axes,
                  units: try container.decodeIfPresent(String.self, forKey: .units),
                  caption: try container.decodeIfPresent(String.self, forKey: .caption) ?? "")
    }

    /// Writes the grid, with its `type`.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An `EncodingError` if a value can't be written.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        try container.encode("grid", forKey: .type)
        try container.encode(rowCount, forKey: .rowCount)
        try container.encode(columnCount, forKey: .columnCount)
        try FigureColumn.Values.numbers(values).encode(to: container.superEncoder(forKey: .values))
        switch axes {
        case .names(let rows, let columns):
            try container.encode(rows, forKey: .rows)
            try container.encode(columns, forKey: .columns)
        case .map(let extent, let crs):
            try container.encode([extent.west, extent.east, extent.south, extent.north], forKey: .extent)
            try container.encode(crs.definition, forKey: .crs)
        }
        try container.encodeIfPresent(units, forKey: .units)
        try container.encode(caption, forKey: .caption)
    }
}
