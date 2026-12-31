//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ViolinGroup.swift
//  PresentationZen
//
//  One group of values in a violin plot.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import DyerlabCore
import Foundation
import Matrix
import PresentationZenCore

/// One group's values, with the shape and summaries a ``ViolinPlot`` draws.
struct ViolinGroup: Identifiable {
    /// The fewest values that get a smoothed shape, which would suggest more than fewer can say.
    static let fewestForShape = 5
    /// The most values a shape is computed from; more are stood in for by their quantiles.
    private static let shapeValues = 400

    /// Its place along the axis.
    let id: Int
    /// Its name.
    let name: String
    /// Its values, in ascending order.
    let values: [Double]

    /// The mean.
    var mean: Double { values.reduce(0, +) / Double(values.count) }

    /// The groups in a table, in the order they first come.
    ///
    /// - Parameter table: A table with the groups' names bound to `x` and the values to `y`.
    /// - Returns: The groups that have finite values.
    static func groups(in table: DataTable) -> [ViolinGroup] {
        var names: [String] = [], values: [String: [Double]] = [:]
        for row in table.plotRows where row.y.isFinite {
            let name = row.x.stringValue ?? row.x.doubleValue.map { $0.formatted() } ?? ""
            if values[name] == nil { names.append(name) }
            values[name, default: []].append(row.y)
        }
        return names.enumerated().map { ViolinGroup(id: $0, name: $1, values: (values[$1] ?? []).sorted()) }
    }

    /// Evenly spaced quantiles that stand in for the values, each the middle of an equal share of them.
    ///
    /// - Parameters:
    ///   - sorted: The values, in ascending order.
    ///   - count: The most to return.
    /// - Returns: The quantiles, or the values themselves if there are no more than `count`. The lowest and highest
    ///   values are kept.
    static func quantiles(of sorted: [Double], count: Int) -> [Double] {
        guard sorted.count > count, count > 1 else { return sorted }
        return (0..<count).map { index in
            index == 0 ? sorted[0] : index == count - 1 ? sorted[sorted.count - 1]
                : sorted[Int((Double(index) + 0.5) / Double(count) * Double(sorted.count))]
        }
    }

    /// The outline between the lowest and highest values, as half-widths from 0 to 1.
    ///
    /// It stops at the data because a statistic often can't pass it: no locus has fewer than one effective allele.
    /// - Parameter points: How many heights the outline has.
    /// - Returns: The outline; empty with too few values or only one distinct value.
    func outline(points: Int = 64) -> [(y: Double, width: Double)] {
        guard values.count >= Self.fewestForShape, let low = values.first, let high = values.last, low < high else {
            return []
        }
        let sample = Self.quantiles(of: values, count: Self.shapeValues), bandwidth = SilvermanBandwidth(values)
        let densities = (0..<points).map { index in
            let y = low + (high - low) * Double(index) / Double(points - 1)
            return (y: y, density: sample.reduce(0) { total, value in
                let z = (y - value) / bandwidth
                return total + exp(-0.5 * z * z)
            })
        }
        let widest = densities.map(\.density).max() ?? 1
        return densities.map { ($0.y, $0.density / widest) }
    }
}
