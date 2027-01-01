//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  viewToWorld.swift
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

/// Transforms a view-space point to world-space coordinates.
///
/// Inverse transform pipeline:
/// 1. Untranslate from canvas center
/// 2. Unapply pan
/// 3. Unapply zoom
/// 4. Return as 3D point with z=0
///
/// - Parameters:
///   - viewPoint: Position in view space
///   - canvasSize: Size of the canvas
///   - camera: Camera state
/// - Returns: World-space coordinate (z=0)
public func viewToWorld(viewPoint: CGPoint, canvasSize: CGSize, camera: Camera2D) -> SIMD3<Float> {
    let centerX = Float(canvasSize.width) / 2.0
    let centerY = Float(canvasSize.height) / 2.0

    // 1. Untranslate from canvas center
    var x = Float(viewPoint.x) - centerX
    var y = Float(viewPoint.y) - centerY

    // 2. Unapply pan
    x -= camera.pan.x
    y -= camera.pan.y

    // 3. Unapply zoom
    x /= camera.zoom
    y /= camera.zoom

    return SIMD3<Float>(x, y, 0)  // z=0 for 2D
}
