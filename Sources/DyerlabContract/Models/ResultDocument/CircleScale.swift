//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CircleScale.swift
//  DyerlabContract
//
//  How big circles are that show numbers.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The sizes of circles that show numbers.
///
/// Areas run evenly from the smallest number to the largest. Areas in proportion to the numbers would hide differences
/// in statistics such as heterozygosity, and couldn't show negative ones.
package struct CircleScale {

    /// The diameters of a map's smallest and largest circles, in points.
    package static let mapDiameters: ClosedRange<Double> = 9...34
    /// Those of a graph drawn by its connections, whose nodes are often close together.
    package static let networkDiameters: ClosedRange<Double> = 6...20
    /// The diameter of every circle when they are all alike, and of one whose number is missing.
    package static let plainDiameter = 12.0

    /// The diameters of the smallest and largest circles, in points.
    package let diameters: ClosedRange<Double>
    /// The smallest and largest numbers, or `nil` if there are none.
    package let range: ClosedRange<Double>?

    /// Creates a scale.
    ///
    /// - Parameters:
    ///   - sizes: The numbers, `nil` where one is missing.
    ///   - diameters: The diameters of the smallest and largest circles (default those of a map).
    package init(_ sizes: [Double?], diameters: ClosedRange<Double> = mapDiameters) {
        self.diameters = diameters
        let known = sizes.compactMap(\.self)
        range = known.min().flatMap { least in known.max().map { least...$0 } }
    }

    /// The diameter of the circle that shows a number.
    ///
    /// - Parameter size: The number, or `nil` if it is missing.
    /// - Returns: The diameter, in points.
    package func diameter(for size: Double?) -> Double {
        guard let size, let range, range.upperBound > range.lowerBound else { return Self.plainDiameter }
        let share = (size - range.lowerBound) / (range.upperBound - range.lowerBound)
        let least = diameters.lowerBound, most = diameters.upperBound
        return (least * least + share * (most * most - least * least)).squareRoot()
    }
}
