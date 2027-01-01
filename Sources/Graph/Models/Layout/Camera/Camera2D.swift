//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Camera2D.swift
//  Graph
//
//  2D camera for graph layout rendering with pan and zoom.
//
//  Created by Rodney Dyer on 2026.06.22.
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

/// 2D camera state for pan and zoom transformations.
public struct Camera2D {
    /// Zoom scale factor (0.1 to 5.0).
    public var zoom: Float = 1.0

    /// Pan offset in view units.
    public var pan: SIMD2<Float> = .zero

    /// Creates a camera with default settings.
    public init() {}

    /// Creates a camera with specific zoom and pan.
    ///
    /// - Parameters:
    ///   - zoom: Initial zoom factor
    ///   - pan: Initial pan offset
    public init(zoom: Float, pan: SIMD2<Float>) {
        self.zoom = zoom
        self.pan = pan
    }
}
