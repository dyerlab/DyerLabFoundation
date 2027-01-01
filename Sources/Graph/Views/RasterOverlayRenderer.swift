//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RasterOverlayRenderer.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if !os(watchOS)
import MapKit
import Matrix

/// Draws a ``RasterOverlay``'s image into its map rectangle.
final class RasterOverlayRenderer: MKOverlayRenderer {
    /// Draws the raster's picture, keeping its cells crisp.
    ///
    /// - Parameters:
    ///   - mapRect: The part of the map needed.
    ///   - zoomScale: The map's scale.
    ///   - context: Where to draw.
    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        guard let overlay = overlay as? RasterOverlay, let image = overlay.image else { return }
        let rect = rect(for: overlay.boundingMapRect)
        context.saveGState()
        // Keep cells as crisp blocks when zoomed in, rather than blurring them together.
        context.interpolationQuality = .none
        // The renderer's context runs y downward, but CGImages draw bottom-up, so flip.
        context.translateBy(x: rect.minX, y: rect.maxY)
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(origin: .zero, size: rect.size))
        context.restoreGState()
    }
}
#endif
