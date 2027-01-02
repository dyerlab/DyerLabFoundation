//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultMap+Drawing.swift
//  DyerlabContract
//
//  How big a map's circles are, and where its lines go.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

extension ResultMap {

    /// How big the circles are.
    package var scale: CircleScale { CircleScale(sizeName == nil ? [] : places.map(\.size)) }

    /// The diameter of the circle that shows a number.
    ///
    /// - Parameter size: The number, or `nil` if it is missing.
    /// - Returns: The diameter, in points.
    package func diameter(for size: Double?) -> Double { scale.diameter(for: size) }

    /// The places, largest circle first so that none hides a smaller one.
    package var placesToDraw: [(offset: Int, element: Place)] {
        places.enumerated().sorted { diameter(for: $0.element.size) > diameter(for: $1.element.size) }
    }

    /// The two ends of each line whose places are both on the map.
    package var lines: [(from: Place, to: Place)] {
        let byName = Dictionary(places.map { ($0.name, $0) }) { first, _ in first }
        return edges.compactMap { edge in byName[edge.from].flatMap { from in byName[edge.to].map { (from, $0) } } }
    }
}
