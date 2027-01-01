//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  fitToView.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation
import simd
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Computes camera settings to fit all nodes in view.
///
/// - Parameters:
///   - state: Layout state
///   - canvasSize: Size of the canvas
///   - margin: Margin factor (default: 0.9 = 10% padding)
/// - Returns: Camera settings that fit all nodes
public func fitToView(state: LayoutState, canvasSize: CGSize, margin: Float = 0.9) -> Camera2D {
    guard state.nodeCount > 0 else { return Camera2D() }

    // Compute bounding box in world space
    var minX: Float = .infinity
    var maxX: Float = -.infinity
    var minY: Float = .infinity
    var maxY: Float = -.infinity

    for pos in state.positions {
        minX = min(minX, pos.x)
        maxX = max(maxX, pos.x)
        minY = min(minY, pos.y)
        maxY = max(maxY, pos.y)
    }

    // Handle degenerate case (all nodes at same position)
    if minX == maxX { minX -= 100; maxX += 100 }
    if minY == maxY { minY -= 100; maxY += 100 }

    let worldWidth = maxX - minX
    let worldHeight = maxY - minY
    let centerX = (minX + maxX) / 2.0
    let centerY = (minY + maxY) / 2.0

    // Compute zoom to fit (with margin)
    let viewWidth = Float(canvasSize.width) * margin
    let viewHeight = Float(canvasSize.height) * margin
    let zoomX = viewWidth / worldWidth
    let zoomY = viewHeight / worldHeight
    let zoom = min(zoomX, zoomY, 5.0)  // Cap at max zoom

    // Compute pan to center
    let pan = SIMD2<Float>(-centerX * zoom, -centerY * zoom)

    return Camera2D(zoom: zoom, pan: pan)
}
