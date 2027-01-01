//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeoJSONCoordinates.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI

/// A GeoJSON `coordinates` array, whose shape depends on the geometry type:
/// a flat `[lon, lat]` pair for `Point`, or a list of such pairs for `LineString`.
enum GeoJSONCoordinates: Decodable {
    /// One position: a node.
    case point([Double])
    /// A line of positions: an edge.
    case lineString([[Double]])

    /// Reads a list of positions if there is one, or else a single position.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` if it is neither.
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let nested = try? container.decode([[Double]].self) {
            self = .lineString(nested)
        } else {
            self = .point(try container.decode([Double].self))
        }
    }
}
