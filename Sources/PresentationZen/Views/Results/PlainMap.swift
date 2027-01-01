//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlainMap.swift
//  PresentationZen
//
//  A map on plain axes, which needs no network and can be drawn as a picture.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// Places on axes of longitude and latitude, scaled alike at the map's middle latitude.
struct PlainMap: View {
    /// The most places that are labelled.
    private static let labelLimit = 25

    /// The map.
    let map: ResultMap

    /// The outlines, lines and places.
    var body: some View {
        let frame = Self.frame(map.places)
        let lines = map.lines, places = map.placesToDraw
        Chart {
            ForEach(lines.indices, id: \.self) { index in
                ForEach([lines[index].from, lines[index].to], id: \.name) { end in
                    LineMark(x: .value("Longitude", end.longitude), y: .value("Latitude", end.latitude),
                             series: .value("Edge", index))
                }
                .foregroundStyle(.gray.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 1))
            }
            ForEach(places, id: \.offset) { _, place in
                PointMark(x: .value("Longitude", place.longitude), y: .value("Latitude", place.latitude))
                    .symbolSize(pow(map.diameter(for: place.size), 2) * .pi / 4)
                    .foregroundStyle(.blue.opacity(map.sizeName != nil && place.size == nil ? 0.15 : 0.6))
                    .annotation(position: .top, spacing: 1) {
                        if places.count <= Self.labelLimit { Text(place.name).font(.caption2) }
                    }
            }
        }
        .chartXScale(domain: frame.longitudes)
        .chartYScale(domain: frame.latitudes)
        .chartXAxisLabel("Longitude")
        .chartYAxisLabel("Latitude")
        .chartLegend(.hidden)
        .chartPlotStyle { $0.aspectRatio(frame.ratio, contentMode: .fit) }
        .padding(8)
    }

    /// The area to show: the places and a margin, no more than twice as long one way as the other.
    ///
    /// - Parameter places: The places.
    /// - Returns: The limits of the axes, and the width over the height that scales them alike.
    static func frame(_ places: [ResultMap.Place])
        -> (longitudes: ClosedRange<Double>, latitudes: ClosedRange<Double>, ratio: Double) {
        let x = places.map(\.longitude), y = places.map(\.latitude)
        guard let west = x.min(), let east = x.max(), let south = y.min(), let north = y.max() else {
            return (-180...180, -90...90, 2)
        }
        let middle = (south + north) / 2, narrowing = max(cos(middle * .pi / 180), 0.05)
        // In degrees of latitude, and at least about a kilometre.
        var width = max((east - west) * narrowing, 0.01) * 1.2, height = max(north - south, 0.01) * 1.2
        width = max(width, height / 2)
        height = max(height, width / 2)
        let reach = width / narrowing / 2, centre = (west + east) / 2
        return (centre - reach ... centre + reach, middle - height / 2 ... middle + height / 2, width / height)
    }
}

// MARK: - Previews

#Preview {
    PlainMap(map: ResultMap([.init("La Paz", latitude: 24.1, longitude: -110.3, size: 0.41),
                             .init("Mulegé", latitude: 26.9, longitude: -112.0, size: 0.72)], sizeName: "He"))
        .frame(width: 500, height: 400)
}
