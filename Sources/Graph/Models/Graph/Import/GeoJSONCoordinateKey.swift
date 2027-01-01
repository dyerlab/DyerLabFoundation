//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeoJSONCoordinateKey.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI

/// Identifies a `Point`'s coordinates so `LineString` endpoints can be matched back to nodes.
struct GeoJSONCoordinateKey: Hashable {
    /// The longitude, in degrees.
    let longitude: Double
    /// The latitude, in degrees.
    let latitude: Double

    /// Takes the coordinates from a GeoJSON position.
    ///
    /// - Parameter pair: The longitude, then the latitude.
    init(_ pair: [Double]) {
        longitude = pair[0]
        latitude = pair[1]
    }
}
