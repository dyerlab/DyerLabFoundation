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
    /// The area Apple's map shows, for its picture.
    @State private var camera: MapCamera?
    /// The size of Apple's map, for its picture.
    @State private var size = CGSize.zero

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
                if background == .plain {
                    PlainMap(map: map)
                        .figurePicture { ResultDocument.Block.map(map).pngData() }
                } else {
                    // Dragging moves this map, so its picture is only copied.
                    appleMap
                        .onMapCameraChange { camera = $0.camera }
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                        .copyableFigurePicture {
                            let picture = await MapSnapshot.pngData(map, camera: camera, size: size,
                                                                    isSatellite: background == .satellite)
                            // Without a network there is no background to fetch.
                            return picture ?? ResultDocument.Block.map(map).pngData()
                        }
                }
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
                    .stroke(Self.lineColor(isSatellite: background == .satellite), lineWidth: 1.5)
            }
            ForEach(map.placesToDraw, id: \.offset) { _, place in
                Annotation(place.name, coordinate: place.coordinate, anchor: .center) {
                    MapPlaceMarker(map: map, place: place)
                }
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

    /// The color of the lines between places.
    ///
    /// - Parameter isSatellite: Whether they are over satellite pictures.
    /// - Returns: A color that shows on the background.
    static func lineColor(isSatellite: Bool) -> Color {
        isSatellite ? .white.opacity(0.85) : .accentColor.opacity(0.6)
    }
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
