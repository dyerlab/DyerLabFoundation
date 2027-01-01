//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  realityColor.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import RealityKit
import SwiftUI

/// Converts a SwiftUI `Color` to RealityKit's `Material.Color` (`UIColor` on
/// iOS/visionOS, `NSColor` on macOS — a nested typealias on `Material`, not a
/// standalone `RealityKit.Color` type) via `Color.Resolved`'s linear RGB
/// components. `Material.Color`'s underlying type always has a matching
/// `init(red:green:blue:alpha:)`, so this needs no platform branching.
///
/// - Parameter color: The color.
/// - Returns: The same color for RealityKit.
func realityColor(from color: SwiftUI.Color) -> RealityKit.Material.Color {
    let resolved = color.resolve(in: EnvironmentValues())
    return RealityKit.Material.Color(red: CGFloat(resolved.red), green: CGFloat(resolved.green),
                                      blue: CGFloat(resolved.blue), alpha: CGFloat(resolved.opacity))
}
