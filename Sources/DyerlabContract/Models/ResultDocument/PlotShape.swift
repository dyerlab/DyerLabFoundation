//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotShape.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// How the values of a density or violin plot are spread, estimated once so that every program draws the same shape.
public struct PlotShape: Equatable, Sendable {
    /// The fewest values a violin's shape is drawn for.
    public static let fewestForViolin = 5
    /// The most groups whose shapes are estimated. More are drawn as boxes, which need only the quartiles.
    public static let mostViolins = 40
    /// The most values a violin's shape is summed over; more are represented by this many quantiles.
    private static let summedValues = 400
    /// The number of places at which a violin's density is estimated.
    private static let violinPoints = 64

    /// The group, or empty for a plot with only one.
    public let name: String
    /// The number of values.
    public let count: Int
    /// The mean.
    public let mean: Double
    /// The lowest value.
    public let lowest: Double
    /// The value a quarter of the way up.
    public let lowerQuartile: Double
    /// The middle value.
    public let median: Double
    /// The value three quarters of the way up.
    public let upperQuartile: Double
    /// The highest value.
    public let highest: Double
    /// Where the density is estimated, in order. Empty if there are too few values, or they don't differ.
    public let places: [Double]
    /// The density at each of ``places``.
    public let densities: [Double]

    /// Creates a shape from its parts, as they are stored.
    init(name: String, count: Int, mean: Double, quartiles: [Double], places: [Double], densities: [Double]) {
        self.name = name
        self.count = count
        self.mean = mean
        (lowest, lowerQuartile, median) = (quartiles[0], quartiles[1], quartiles[2])
        (upperQuartile, highest) = (quartiles[3], quartiles[4])
        self.places = places
        self.densities = densities
    }

    /// Summarizes values.
    ///
    /// - Parameters:
    ///   - sorted: The values, in order; at least one.
    ///   - name: The group.
    ///   - curve: The density.
    private init(sorted: [Double], name: String, curve: [DensityPoint]) {
        self.init(name: name, count: sorted.count, mean: sorted.reduce(0, +) / Double(sorted.count),
                  quartiles: [0, 0.25, 0.5, 0.75, 1].map { sorted.quantile($0) },
                  places: curve.map(\.x), densities: curve.map(\.density))
    }

    // MARK: - Estimating

    /// Estimates the shapes that a form of plot draws.
    ///
    /// - Parameters:
    ///   - table: The values, with roles for the axes.
    ///   - form: How they are drawn.
    /// - Returns: One shape for a density, one for each group for violins, and otherwise none.
    public static func shapes(of table: ResultTable, form: PlotForm) -> [PlotShape] {
        switch form {
        case .density:
            guard case .numbers(let values)? = table.columns.first(where: { $0.role == .y })?.values else { return [] }
            return density(of: values.compactMap(\.self)).map { [$0] } ?? []
        case .violins: return violins(of: table)
        case .histogram, .bars, .scatter, .positions: return []
        }
    }

    /// Estimates the shape of a density plot, which runs past the values at each end as R's `density()` does.
    ///
    /// - Parameter values: The values. Those that aren't finite are left out.
    /// - Returns: The shape, or `nil` if no value is finite.
    public static func density(of values: [Double]) -> PlotShape? {
        let sorted = values.filter(\.isFinite).sorted()
        return sorted.isEmpty ? nil : PlotShape(sorted: sorted, name: "", curve: KernelDensity(sorted))
    }

    /// Estimates the shapes of a violin plot, which end at the lowest and highest values.
    ///
    /// - Parameter table: The values, with the groups bound to `x` and the numbers to `y`.
    /// - Returns: The shapes, in the order the groups first appear. There are none if a role isn't bound.
    public static func violins(of table: ResultTable) -> [PlotShape] {
        let groups = groups(of: table)
        return groups.map { group in
            PlotShape(sorted: group.values, name: group.name,
                      curve: groups.count > mostViolins ? [] : violin(group.values))
        }
    }

    /// The values of each group of a violin plot, sorted, in the order the groups first appear.
    ///
    /// - Parameter table: The values, with the groups bound to `x` and the numbers to `y`.
    /// - Returns: The groups.
    package static func groups(of table: ResultTable) -> [(name: String, values: [Double])] {
        guard let x = table.columns.first(where: { $0.role == .x }),
              case .numbers(let numbers)? = table.columns.first(where: { $0.role == .y })?.values else { return [] }
        let labels: [String?] = switch x.values {
        case .text(let names): names
        case .numbers(let numbers):
            numbers.map { $0.map { $0.formatted(.number.grouping(.never).locale(Locale(identifier: "en_US"))) } }
        case .dates(let dates): dates.map { $0?.formatted(.iso8601.year().month().day()) }
        }
        var names: [String] = [], values: [String: [Double]] = [:]
        for case (let name?, let value?) in zip(labels, numbers) where value.isFinite {
            if values[name] == nil { names.append(name) }
            values[name, default: []].append(value)
        }
        return names.map { ($0, (values[$0] ?? []).sorted()) }
    }

    /// Estimates a violin's density between the lowest and highest values.
    private static func violin(_ sorted: [Double]) -> [DensityPoint] {
        guard sorted.count >= fewestForViolin, let low = sorted.first, let high = sorted.last, low < high else {
            return []
        }
        let sample = quantiles(of: sorted, count: summedValues), bandwidth = SilvermanBandwidth(sorted)
        let scale = 1 / (Double(sample.count) * bandwidth * (2 * Double.pi).squareRoot())
        return (0..<violinPoints).map { index in
            let place = low + (high - low) * Double(index) / Double(violinPoints - 1)
            return DensityPoint(x: place, density: scale * sample.reduce(0) { total, value in
                let z = (place - value) / bandwidth
                return total + exp(-0.5 * z * z)
            })
        }
    }

    /// Evenly spaced quantiles, always with the lowest and highest values.
    ///
    /// - Parameters:
    ///   - sorted: The values, in order.
    ///   - count: The number of quantiles.
    /// - Returns: The quantiles, or the values themselves if there are no more than `count`.
    static func quantiles(of sorted: [Double], count: Int) -> [Double] {
        guard sorted.count > count, count > 1 else { return sorted }
        return (0..<count).map { index in
            index == 0 ? sorted[0] : index == count - 1 ? sorted[sorted.count - 1]
                : sorted[Int((Double(index) + 0.5) / Double(count) * Double(sorted.count))]
        }
    }
}
