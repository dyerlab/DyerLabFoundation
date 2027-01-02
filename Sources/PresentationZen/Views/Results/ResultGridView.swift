//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultGridView.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import SwiftUI

/// A result's grid: a heatmap with its rows named, or a map layer as it lies, with the colors' values beside it.
public struct ResultGridView: View {
    /// The height it is shown at.
    private static let height = 360.0

    /// The grid.
    private let grid: ResultGrid
    /// Whether it is drawn once, for a picture.
    private let isPicture: Bool
    /// The colors values are drawn in.
    private let ramp: RasterColorRamp
    /// A map layer, with a pixel for each cell.
    private let layer: CGImage?

    /// Creates a view.
    ///
    /// - Parameters:
    ///   - grid: The grid.
    ///   - ramp: The colors values are drawn in (default viridis).
    ///   - isPicture: Whether it is drawn once, for a picture (default `false`).
    public init(_ grid: ResultGrid, ramp: RasterColorRamp = .viridis, isPicture: Bool = false) {
        self.grid = grid
        self.ramp = ramp
        self.isPicture = isPicture
        layer = if case .map = grid.axes, let range = grid.range {
            ramp.makeImage(values: grid.values.map { $0 ?? .nan }, width: grid.columnCount, height: grid.rowCount,
                           valueRange: range)
        } else { nil }
    }

    /// The heatmap or the layer.
    public var body: some View {
        switch grid.axes {
        case .names(let rows, let columns):
            MatrixHeatmap(MatrixHeatmapData(rowNames: rows, columnNames: columns,
                                            values: grid.values.map { $0 ?? .nan }, units: grid.units),
                          ramp: ramp, isPicture: isPicture)
                .frame(minHeight: Self.height)
        case .map(let extent, let crs):
            HStack(spacing: 8) {
                if let layer {
                    Image(decorative: layer, scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .aspectRatio(Self.aspectRatio(of: extent, crs), contentMode: .fit)
                        .border(.separator)
                }
                ColorBar(ramp: ramp, range: grid.range, units: grid.units)
                    .frame(width: 64)
            }
            .frame(height: Self.height)
        }
    }

    /// The layer's width over its height on the ground. A degree of longitude is shorter away from the equator.
    private static func aspectRatio(of extent: RasterExtent, _ crs: CoordinateReferenceSystem) -> Double {
        let ratio = extent.width / extent.height
        return crs.isGeographic ? ratio * cos((extent.north + extent.south) / 2 * .pi / 180) : ratio
    }
}

// MARK: - Previews

#Preview("Heatmap") {
    let names = ["A", "B", "C", "D", "E"]
    if let grid = ResultGrid(rows: names, columns: names, values: (0..<25).map { Double(abs($0 / 5 - $0 % 5)) * 10 },
                             units: "km") {
        ResultGridView(grid)
            .padding()
            .frame(width: 520, height: 420)
    }
}

#Preview("Map layer") {
    if let bounds = GeographicBounds(west: -114, east: -110, south: 24, north: 28),
       let raster = Raster(name: "elevation", rows: 40, cols: 40, bounds: bounds,
                           values: (0..<1600).map { Float(($0 / 40) * ($0 % 40)) }) {
        ResultGridView(ResultGrid(raster, units: "m"), ramp: .terrain)
            .padding()
            .frame(width: 520, height: 420)
    }
}
