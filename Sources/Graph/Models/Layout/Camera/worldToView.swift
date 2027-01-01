//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  worldToView.swift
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

/// Transforms a world-space point to view-space coordinates.
///
/// Transform pipeline:
/// 1. Project 3D → 2D (ignore z)
/// 2. Apply zoom
/// 3. Apply pan
/// 4. Translate to canvas center
///
/// - Parameters:
///   - worldPoint: Position in world space
///   - canvasSize: Size of the canvas
///   - camera: Camera state
/// - Returns: View-space coordinate
public func worldToView(worldPoint: SIMD3<Float>, canvasSize: CGSize, camera: Camera2D) -> CGPoint {
    // 1. Project 3D → 2D (ignore z)
    let x = worldPoint.x
    let y = worldPoint.y

    // 2. Apply zoom
    let scaled = SIMD2<Float>(x, y) * camera.zoom

    // 3. Apply pan
    let panned = scaled + camera.pan

    // 4. Translate to canvas center
    let centerX = Float(canvasSize.width) / 2.0
    let centerY = Float(canvasSize.height) / 2.0
    let viewX = panned.x + centerX
    let viewY = panned.y + centerY

    return CGPoint(x: Double(viewX), y: Double(viewY))
}
