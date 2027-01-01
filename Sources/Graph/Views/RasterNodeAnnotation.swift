//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RasterNodeAnnotation.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if !os(watchOS)
import MapKit
import Matrix
import SwiftUI

/// A graph node's marker on the map.
final class RasterNodeAnnotation: NSObject, MKAnnotation {
    /// Where the node is.
    let coordinate: CLLocationCoordinate2D
    /// The node's name.
    let title: String?
    /// The node's color.
    let color: Color

    /// Creates a marker.
    ///
    /// - Parameters:
    ///   - coordinate: Where the node is.
    ///   - title: The node's name.
    ///   - color: The node's color.
    init(coordinate: CLLocationCoordinate2D, title: String, color: Color) {
        self.coordinate = coordinate
        self.title = title
        self.color = color
    }
}
#endif
