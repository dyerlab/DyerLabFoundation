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
//  PresentationZen
//
//  How big a map's circles are, and where its lines go.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics

extension ResultMap {

    /// The diameters of the smallest and largest circles, in points.
    static let diameters: ClosedRange<Double> = 9...34
    /// The diameter of every circle when they are all alike, and of a place whose number is missing.
    static let plainDiameter = 12.0

    /// The smallest and largest numbers shown, or `nil` if there are none.
    var sizeRange: ClosedRange<Double>? {
        let sizes = places.compactMap(\.size)
        guard sizeName != nil, let least = sizes.min(), let most = sizes.max() else { return nil }
        return least...most
    }

    /// The diameter of the circle that shows a number.
    ///
    /// Areas run evenly from the smallest number to the largest. Areas in proportion to the numbers would hide
    /// differences in statistics such as heterozygosity, and couldn't show negative ones.
    ///
    /// - Parameter size: The number, or `nil` if it is missing.
    /// - Returns: The diameter, in points.
    func diameter(for size: Double?) -> Double {
        guard let size, let range = sizeRange, range.upperBound > range.lowerBound else { return Self.plainDiameter }
        let share = (size - range.lowerBound) / (range.upperBound - range.lowerBound)
        let least = Self.diameters.lowerBound, most = Self.diameters.upperBound
        return (least * least + share * (most * most - least * least)).squareRoot()
    }

    /// The places, largest circle first so that none hides a smaller one.
    var placesToDraw: [(offset: Int, element: Place)] {
        places.enumerated().sorted { diameter(for: $0.element.size) > diameter(for: $1.element.size) }
    }

    /// The two ends of each line whose places are both on the map.
    var lines: [(from: Place, to: Place)] {
        let byName = Dictionary(places.map { ($0.name, $0) }) { first, _ in first }
        return edges.compactMap { edge in byName[edge.from].flatMap { from in byName[edge.to].map { (from, $0) } } }
    }
}
