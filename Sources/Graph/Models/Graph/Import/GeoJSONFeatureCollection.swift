//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeoJSONFeatureCollection.swift
//  Graph
//
//  A hand-rolled minimal GeoJSON model: only the shapes `importGeoJSON` needs
//  (a `FeatureCollection` of `Point` and `LineString` features).
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI

/// A whole GeoJSON file.
struct GeoJSONFeatureCollection: Decodable {
    /// The nodes and edges, in the file's order.
    let features: [GeoJSONFeature]
}
