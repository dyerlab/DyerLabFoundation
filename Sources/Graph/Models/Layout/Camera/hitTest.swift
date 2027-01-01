//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  hitTest.swift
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

/// Finds the index of the node under the cursor.
///
/// - Parameters:
///   - viewPoint: Cursor position in view space
///   - state: Layout state
///   - camera: Camera state
///   - canvasSize: Size of the canvas
/// - Returns: Node index if hit, nil otherwise
public func hitTest(viewPoint: CGPoint, state: LayoutState, camera: Camera2D, canvasSize: CGSize) -> Int? {
    let worldPoint = viewToWorld(viewPoint: viewPoint, canvasSize: canvasSize, camera: camera)

    for i in 0..<state.nodeCount {
        let delta = worldPoint - state.positions[i]
        let distance = simd_length(delta)
        if distance <= state.radii[i] {
            return i
        }
    }
    return nil
}
