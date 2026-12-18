//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PieSliceOrder.swift
//  PresentationZenCore
//
//  A pie's color scale and legend list slice names in some order. Alphabetical suits arbitrary names; table order
//  suits categories with a meaning, such as "none" before the kinds of damage, or a protocol's own order.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The order a ``PiePlot`` lists slice names in its legend and color scale.
public enum PieSliceOrder: Hashable, Sendable {
    /// Slice names sorted alphabetically.
    case alphabetical
    /// Slice names in the order they first appear in the table.
    case table
}
