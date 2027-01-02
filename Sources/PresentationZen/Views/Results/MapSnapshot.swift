//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MapSnapshot.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import MapKit
import SwiftUI

/// A picture of a result's map on Apple's tiles, showing the area the map on screen shows.
///
/// A live map can't be drawn into an image, so the background comes from `MKMapSnapshotter` and the circles and lines
/// are drawn over it here.
struct MapSnapshot: View {
    /// The map.
    let map: ResultMap
    /// The background, and where each coordinate falls on it.
    let snapshot: MKMapSnapshotter.Snapshot
    /// The background's size, in points.
    let size: CGSize
    /// Whether the background is satellite pictures.
    let isSatellite: Bool

    /// The background, lines, circles and names, with the legend under them.
    var body: some View {
        VStack(alignment: .leading) {
            ZStack {
                Image(dlImage: snapshot.image)
                    .resizable()
                lines
                ForEach(map.placesToDraw, id: \.offset) { _, place in
                    MapPlaceMarker(map: map, place: place)
                        .overlay(alignment: .bottom) { name(place.name) }
                        .position(point(for: place))
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            MapSizeLegend(name: map.sizeName, scale: map.scale)
                .padding(.leading, 8)
        }
    }

    /// Where a place falls on the background.
    ///
    /// - Parameter place: The place.
    /// - Returns: Its point, from the top left.
    func point(for place: ResultMap.Place) -> CGPoint {
        let point = snapshot.point(for: place.coordinate)
        #if os(macOS)
        // AppKit's images are measured up from the bottom.
        return CGPoint(x: point.x, y: size.height - point.y)
        #else
        return point
        #endif
    }

    /// The lines between places.
    private var lines: some View {
        Path { path in
            for line in map.lines {
                path.move(to: point(for: line.from))
                path.addLine(to: point(for: line.to))
            }
        }
        .stroke(ResultMapView.lineColor(isSatellite: isSatellite), lineWidth: 1.5)
    }

    /// A place's name under its circle, outlined as Apple's are.
    private func name(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(isSatellite ? .white : .black)
            .shadow(color: isSatellite ? .black : .white, radius: 1)
            .fixedSize()
            .offset(y: 14)
    }

    /// Fetches the background the map on screen shows, and draws the picture.
    ///
    /// - Parameters:
    ///   - map: The map.
    ///   - camera: What the map on screen shows, or `nil` if it hasn't said.
    ///   - size: The size of the map on screen, in points.
    ///   - isSatellite: Whether the background is satellite pictures.
    /// - Returns: A PNG, or `nil` if the background can't be fetched.
    static func pngData(_ map: ResultMap, camera: MapCamera?, size: CGSize, isSatellite: Bool) async -> Data? {
        guard let camera else { return nil }
        return await pngData(map, size: size, isSatellite: isSatellite) { options in
            options.camera = MKMapCamera(lookingAtCenter: camera.centerCoordinate, fromDistance: camera.distance,
                                         pitch: camera.pitch, heading: camera.heading)
        }
    }

    /// Fetches a road map of every place, and draws the picture.
    ///
    /// - Parameters:
    ///   - map: The map.
    ///   - size: The picture's size, in points.
    /// - Returns: A PNG, or `nil` if there are no places or the background can't be fetched.
    static func pngData(_ map: ResultMap, size: CGSize) async -> Data? {
        guard let region = MKCoordinateRegion(coordinates: map.places.map(\.coordinate)) else { return nil }
        return await pngData(map, size: size, isSatellite: false) { options in
            // Room for the circles and names at the edges, and for a single place.
            options.region = MKCoordinateRegion(center: region.center, span: MKCoordinateSpan(
                latitudeDelta: max(0.02, region.span.latitudeDelta * 1.2),
                longitudeDelta: max(0.02, region.span.longitudeDelta * 1.2)))
        }
    }

    /// Fetches the background and draws the picture.
    private static func pngData(_ map: ResultMap, size: CGSize, isSatellite: Bool,
                                aim: (MKMapSnapshotter.Options) -> Void) async -> Data? {
        guard size.width > 0, size.height > 0 else { return nil }
        let options = MKMapSnapshotter.Options()
        options.size = size
        aim(options)
        options.preferredConfiguration = isSatellite ? MKImageryMapConfiguration() : MKStandardMapConfiguration()
        #if os(macOS)
        options.appearance = NSAppearance(named: .aqua)
        #else
        options.traitCollection = UITraitCollection(userInterfaceStyle: .light)
        #endif
        guard let snapshot = try? await MKMapSnapshotter(options: options).start() else { return nil }
        let legendHeight: CGFloat = map.sizeName == nil ? 0 : 40
        return MapSnapshot(map: map, snapshot: snapshot, size: size, isSatellite: isSatellite)
            .pngData(PlotImageFormat(size: CGSize(width: size.width, height: size.height + legendHeight), scale: 2,
                                     padding: 0))
    }
}

// MARK: - Previews

#Preview {
    @Previewable @State var snapshot: MKMapSnapshotter.Snapshot?
    let map = ResultMap([.init("La Paz", latitude: 24.1, longitude: -110.3, size: 0.41),
                         .init("Mulegé", latitude: 26.9, longitude: -112.0, size: 0.72)], sizeName: "He")
    let size = CGSize(width: 500, height: 400)
    Group {
        if let snapshot { MapSnapshot(map: map, snapshot: snapshot, size: size, isSatellite: false) }
    }
    .frame(width: 520, height: 450)
    .task {
        let options = MKMapSnapshotter.Options()
        options.size = size
        options.region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 25.5, longitude: -111.2),
                                            span: MKCoordinateSpan(latitudeDelta: 5, longitudeDelta: 5))
        snapshot = try? await MKMapSnapshotter(options: options).start()
    }
}
