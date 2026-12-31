//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ComponentPacking.swift
//  PresentationZen
//
//  Sets the separate parts of a graph's layout side by side, to fill the page.
//
//  Each part is turned so that it is longest across the page, and put in rows, tallest first. The width of the rows is
//  the one that lets everything be drawn largest. Distances within a part don't change.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The separate parts of a layout, packed into a page.
enum ComponentPacking {

    /// The page's width over its height.
    private static let aspect = 1.4
    /// The gap between parts, as a share of the largest part's length.
    private static let gap = 0.12

    /// Packs the parts of a layout.
    ///
    /// - Parameters:
    ///   - positions: The nodes' positions.
    ///   - parts: The indices of the nodes in each part, every node in exactly one.
    /// - Returns: New positions, in the same order.
    static func pack(_ positions: [SIMD2<Double>], parts: [[Int]]) -> [SIMD2<Double>] {
        let turned = parts.filter { !$0.isEmpty }.map { part in (part: part, box: turn(part.map { positions[$0] })) }
            .sorted { ($0.box.size.y, $0.box.size.x) > ($1.box.size.y, $1.box.size.x) }
        let longest = turned.map(\.box.size.x).max() ?? 0
        let space = longest > 0 ? longest * gap : 1
        // Every width at which some first few parts just fit in a row.
        var widths: [Double] = [], total = 0.0
        for item in turned {
            total += item.box.size.x + space
            widths.append(max(total, longest + space))
        }
        let sizes = turned.map(\.box.size)
        let tries = widths.map { rows(sizes, width: $0, space: space) }
        guard let best = tries.min(by: { extent($0) < extent($1) }) else { return positions }
        var result = positions
        for (item, corner) in zip(turned, best.corners) {
            for (node, place) in zip(item.part, item.box.places) { result[node] = corner + place }
        }
        return result
    }

    /// The size a page of the right shape needs to hold some rows.
    private static func extent(_ rows: (corners: [SIMD2<Double>], size: SIMD2<Double>)) -> Double {
        max(rows.size.x / aspect, rows.size.y)
    }

    /// Puts boxes in rows no wider than a limit.
    private static func rows(_ sizes: [SIMD2<Double>], width: Double, space: Double)
        -> (corners: [SIMD2<Double>], size: SIMD2<Double>) {
        var corners: [SIMD2<Double>] = [], corner = SIMD2<Double>(), height = 0.0, widest = 0.0
        for size in sizes {
            if corner.x > 0, corner.x + size.x + space > width * (1 + 1e-9) {
                corner = SIMD2(0, corner.y + height + space)
                height = 0
            }
            corners.append(corner)
            corner.x += size.x + space
            height = max(height, size.y)
            widest = max(widest, corner.x - space)
        }
        return (corners, SIMD2(widest, corner.y + height))
    }

    /// Turns points so that they spread most along x, with their lower left corner at zero.
    private static func turn(_ points: [SIMD2<Double>]) -> (places: [SIMD2<Double>], size: SIMD2<Double>) {
        let center = points.reduce(SIMD2(), +) / Double(points.count)
        var xx = 0.0, xy = 0.0, yy = 0.0
        for point in points {
            let d = point - center
            xx += d.x * d.x
            xy += d.x * d.y
            yy += d.y * d.y
        }
        let angle = atan2(2 * xy, xx - yy) / 2, c = cos(angle), s = sin(angle)
        let places = points.map { point in
            let d = point - center
            return SIMD2(c * d.x + s * d.y, c * d.y - s * d.x)
        }
        let least = places.reduce(places[0]) { SIMD2(min($0.x, $1.x), min($0.y, $1.y)) }
        let most = places.reduce(places[0]) { SIMD2(max($0.x, $1.x), max($0.y, $1.y)) }
        return (places.map { $0 - least }, most - least)
    }
}
