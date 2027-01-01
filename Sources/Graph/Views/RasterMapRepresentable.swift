//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RasterMapRepresentable.swift
//  Graph
//
//  The `MKMapView` behind `RasterMapView`. Graph edges and nodes are drawn
//  as MapKit overlays and annotations here, rather than layering SwiftUI's
//  `Map` over the raster, so they sit above the raster rather than under it.
//  The overlay image is only rebuilt when the raster or its styling change:
//  colour-mapping millions of cells on every SwiftUI update would stall the UI.
//
//  Created by Rodney Dyer on 2026.11.03.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if !os(watchOS)
import MapKit
import Matrix
import SwiftUI

/// Hosts an `MKMapView` showing a raster overlay and, optionally, a graph.
@MainActor
struct RasterMapRepresentable {
    /// The raster.
    let raster: Raster
    /// The graph drawn above it, if any.
    let graph: Graph?
    /// The raster's colors.
    let colorRamp: RasterColorRamp
    /// The values at the two ends of the colors; `nil` uses the raster's own range.
    let valueRange: ClosedRange<Float>?
    /// How opaque the raster is, from 0 to 1.
    let opacity: Double

    /// Makes the object that draws the overlays.
    ///
    /// - Returns: The coordinator.
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    /// Makes the map, showing the whole raster.
    private func makeMapView(coordinator: Coordinator) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = coordinator
        mapView.preferredConfiguration = MKHybridMapConfiguration(elevationStyle: .flat)
        mapView.showsScale = true
        update(mapView, coordinator: coordinator)
        let overlayRect = mapView.overlays.compactMap { $0 as? RasterOverlay }.first?.boundingMapRect
        if let overlayRect {
            mapView.setVisibleMapRect(overlayRect, edgePadding: .init(top: 24, left: 24, bottom: 24, right: 24),
                                      animated: false)
        }
        return mapView
    }

    /// Brings the map up to date, rebuilding only what changed.
    private func update(_ mapView: MKMapView, coordinator: Coordinator) {
        let style = Coordinator.Style(raster: raster, colorRamp: colorRamp, valueRange: valueRange)
        if coordinator.style != style {
            mapView.removeOverlays(mapView.overlays.filter { $0 is RasterOverlay })
            // Insert at the bottom so graph edges stay drawn above the raster.
            mapView.insertOverlay(RasterOverlay(raster: raster, colorRamp: colorRamp, valueRange: valueRange),
                                  at: 0, level: .aboveRoads)
            coordinator.style = style
        }
        coordinator.opacity = opacity
        for overlay in mapView.overlays {
            (mapView.renderer(for: overlay) as? RasterOverlayRenderer)?.alpha = opacity
        }
        if coordinator.graphID != graph.map(ObjectIdentifier.init) {
            showGraph(on: mapView)
            coordinator.graphID = graph.map(ObjectIdentifier.init)
        }
    }

    /// Replaces the lines and markers on the map with the graph's.
    private func showGraph(on mapView: MKMapView) {
        mapView.removeOverlays(mapView.overlays.filter { $0 is MKPolyline })
        mapView.removeAnnotations(mapView.annotations)
        guard let graph else { return }
        for edge in graph.edges {
            guard let from = graph.node(id: edge.fromNode)?.coordinate,
                  let to = graph.node(id: edge.toNode)?.coordinate else { continue }
            mapView.addOverlay(MKPolyline(coordinates: [from, to], count: 2), level: .aboveRoads)
        }
        mapView.addAnnotations(graph.nodes.compactMap { node in
            node.coordinate.map { RasterNodeAnnotation(coordinate: $0, title: node.name, color: node.color) }
        })
    }

    // MARK: - Coordinator

    /// Draws the overlays and node markers, and remembers what's on the map to avoid redundant rebuilds.
    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {

        /// Everything the overlay image depends on.
        struct Style: Equatable {
            /// The raster.
            let raster: Raster
            /// Its colors.
            let colorRamp: RasterColorRamp
            /// The values at the two ends of the colors.
            let valueRange: ClosedRange<Float>?
        }

        /// How the raster on the map was drawn; `nil` before there is one.
        var style: Style?
        /// How opaque the raster is, from 0 to 1.
        var opacity: Double = 1
        /// The graph on the map.
        var graphID: ObjectIdentifier?

        /// Draws an overlay: the raster, or an edge as a white line.
        ///
        /// - Parameters:
        ///   - mapView: The map.
        ///   - overlay: The overlay.
        /// - Returns: Its renderer.
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let raster = overlay as? RasterOverlay {
                let renderer = RasterOverlayRenderer(overlay: raster)
                renderer.alpha = opacity
                return renderer
            }
            if let line = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: line)
                renderer.strokeColor = .white.withAlphaComponent(0.8)
                renderer.lineWidth = 1.5
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        /// Draws a node as a dot in its color.
        ///
        /// - Parameters:
        ///   - mapView: The map.
        ///   - annotation: The annotation.
        /// - Returns: The dot, or `nil`, which leaves the annotation to MapKit, if it isn't a node.
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let node = annotation as? RasterNodeAnnotation else { return nil }
            let identifier = "node"
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
                ?? MKAnnotationView(annotation: node, reuseIdentifier: identifier)
            view.annotation = node
            view.canShowCallout = true
            view.frame.size = CGSize(width: 12, height: 12)
            #if os(macOS)
            view.wantsLayer = true
            guard let layer = view.layer else { return view }
            #else
            let layer = view.layer
            #endif
            layer.backgroundColor = node.color.cgColor
            layer.cornerRadius = 6
            layer.borderWidth = 1.5
            layer.borderColor = CGColor(gray: 1, alpha: 1)
            return view
        }
    }
}

// MARK: - Platform hosting

#if os(macOS)
extension RasterMapRepresentable: NSViewRepresentable {
    /// Makes the map.
    ///
    /// - Parameter context: Holds the coordinator.
    /// - Returns: The map.
    func makeNSView(context: Context) -> MKMapView {
        makeMapView(coordinator: context.coordinator)
    }

    /// Brings the map up to date.
    ///
    /// - Parameters:
    ///   - mapView: The map.
    ///   - context: Holds the coordinator.
    func updateNSView(_ mapView: MKMapView, context: Context) {
        update(mapView, coordinator: context.coordinator)
    }
}
#else
extension RasterMapRepresentable: UIViewRepresentable {
    /// Makes the map.
    ///
    /// - Parameter context: Holds the coordinator.
    /// - Returns: The map.
    func makeUIView(context: Context) -> MKMapView {
        makeMapView(coordinator: context.coordinator)
    }

    /// Brings the map up to date.
    ///
    /// - Parameters:
    ///   - mapView: The map.
    ///   - context: Holds the coordinator.
    func updateUIView(_ mapView: MKMapView, context: Context) {
        update(mapView, coordinator: context.coordinator)
    }
}
#endif
#endif
