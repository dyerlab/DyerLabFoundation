//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultMapView.swift
//  PresentationZen
//
//  Draws a result's map over Apple's maps, or on its own.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import MapKit
import SwiftUI

/// A result's map, on a road map, on satellite imagery, or on plain axes.
///
/// The first two fetch the pictures of the area from Apple. Plain axes use no network.
public struct ResultMapView: View {

    /// What the places are drawn on.
    private enum Background: String, CaseIterable, Identifiable {
        /// Apple's map, satellite pictures, or outlines drawn without a network.
        case standard = "Standard", satellite = "Satellite", plain = "Plain"

        /// The background itself.
        var id: Self { self }
    }

    /// The map.
    public let map: ResultMap

    /// The background chosen.
    @State private var background = Background.standard

    /// Creates the view.
    ///
    /// - Parameter map: The map.
    public init(_ map: ResultMap) {
        self.map = map
    }

    /// The map, the choice of background, and what the sizes mean.
    public var body: some View {
        VStack(alignment: .leading) {
            Group {
                if background == .plain { PlainMap(map: map) } else { appleMap }
            }
            .frame(maxWidth: .infinity, minHeight: 480, maxHeight: 480)
            .clipShape(.rect(cornerRadius: 10))
            HStack {
                MapSizeLegend(name: map.sizeName, scale: map.scale)
                Spacer()
                Picker("Background", selection: $background) {
                    ForEach(Background.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help("Standard and Satellite fetch pictures of the area from Apple. Plain uses no network.")
            }
        }
    }

    /// The places and lines on Apple's map.
    private var appleMap: some View {
        let lines = map.lines
        return Map {
            ForEach(lines.indices, id: \.self) { index in
                MapPolyline(coordinates: [lines[index].from.coordinate, lines[index].to.coordinate])
                    .stroke(background == .satellite ? Color.white.opacity(0.85) : Color.accentColor.opacity(0.6),
                            lineWidth: 1.5)
            }
            ForEach(map.placesToDraw, id: \.offset) { _, place in
                Annotation(place.name, coordinate: place.coordinate, anchor: .center) { marker(place) }
            }
        }
        .mapStyle(background == .satellite ? .imagery : .standard)
        .mapControls {
            #if os(macOS)
            MapZoomStepper()
            #endif
            MapScaleView()
        }
    }

    /// A place's circle, pale if its value isn't known.
    private func marker(_ place: ResultMap.Place) -> some View {
        let isMissing = map.sizeName != nil && place.size == nil
        return Circle()
            .fill(.tint.opacity(isMissing ? 0.15 : 0.75))
            .stroke(isMissing ? AnyShapeStyle(.tint) : AnyShapeStyle(.white), lineWidth: 1.5)
            .frame(width: map.diameter(for: place.size), height: map.diameter(for: place.size))
            .help(map.sizeName.map { "\(place.name): \($0) \(place.size.map(ResultTable.text) ?? "missing")" }
                  ?? place.name)
    }
}

private extension ResultMap.Place {
    /// Where it is.
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
}

// MARK: - Previews

#Preview {
    ResultMapView(ResultMap([
        .init("La Paz", latitude: 24.1, longitude: -110.3, size: 0.41),
        .init("Loreto", latitude: 26.0, longitude: -111.3),
        .init("Mulegé", latitude: 26.9, longitude: -112.0, size: 0.72),
    ], edges: [.init(from: "La Paz", to: "Loreto")], sizeName: "He"))
        .padding()
        .frame(width: 640)
}
