//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GravitySurface.swift
//  Graph
//
//  A continuous surface of source-sink scores between the populations of a graph, a port of gstudio's
//  gravity_surface() for populations placed by their coordinates. Fixture:
//  Tests/GraphTests/Fixtures/generate_gravity_surface_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation
import Matrix

/// Source–sink scores spread over a map: high ground sends genes, low ground receives them.
///
/// Every cell is filled from the populations of the one connected component it belongs to, because scores are relative
/// within a component and can't be compared across them. Distances are in degrees, as on an unprojected map. The
/// surface is a picture of the scores, not a prediction for places without samples.
public struct GravitySurface: Sendable {

    /// The surface, on longitude and latitude (EPSG:4326); `Float.nan` outside the mask. Draw it with `RasterMapView`.
    public let raster: Raster

    /// The component each cell belongs to, numbered as by `SourceSinkScore.component`, in the raster's cell order;
    /// `nil` outside the mask.
    public let components: [Int?]

    /// Computes the surface.
    ///
    /// - Parameters:
    ///   - graph: A population graph whose nodes all have coordinates.
    ///   - gamma: The bandwidth multiplier of the scores (default 0.5).
    ///   - values: Values by node to map in place of the scores, or `nil` (the default).
    ///   - mask: What the surface surrounds (default ``SurfaceMask/hull``).
    ///   - maskDistance: How far beyond that it extends, in degrees; `nil` (the default) for 1.2 times the median
    ///     distance between nearest neighbours.
    ///   - interpolation: How cells are filled (default ``SurfaceInterpolation/interpolate``).
    ///   - clip: Polygons to keep the surface inside, such as a coastline, each a list of rings; a ring inside another
    ///     is a hole. Empty (the default) for no clipping.
    ///   - gridSize: The rows and columns of the grid (default 140).
    /// - Returns: `nil` if there are fewer than two nodes, one has no coordinate or value, the scores can't be
    ///   computed, the grid leaves the map or a setting is out of range.
    public init?(graph: Graph, gamma: Double = 0.5, values: [String: Double]? = nil, mask: SurfaceMask = .hull,
                 maskDistance: Double? = nil, interpolation: SurfaceInterpolation = .interpolate,
                 clip: [[[CLLocationCoordinate2D]]] = [], gridSize: Int = 140) {
        let nodes = graph.nodes
        let points = nodes.compactMap { node in node.coordinate.map { SIMD2($0.longitude, $0.latitude) } }
        let scores = values ?? SourceSinkScores(graph: graph, gamma: gamma).map { result in
            Dictionary(result.scores.map { ($0.stratum, $0.s) }, uniquingKeysWith: { first, _ in first })
        }
        let z = nodes.compactMap { scores?[$0.name] }
        guard nodes.count > 1, points.count == nodes.count, z.count == nodes.count, z.allSatisfy(\.isFinite),
              gridSize >= 2, maskDistance.map({ $0 >= 0 && $0.isFinite }) ?? true else { return nil }

        // Grid: the nodes' extent and a margin that holds the whole mask.
        let low = points.dropFirst().reduce(points[0]) { pointwiseMin($0, $1) }
        let high = points.dropFirst().reduce(points[0]) { pointwiseMax($0, $1) }
        let spread = high - low
        let nearest = points.indices.map { i in
            points.indices.filter { $0 != i }.map { Self.distance(points[i], points[$0]) }.min() ?? 0
        }
        // Near-coincident nodes would shrink the spacing towards 0, so it has a floor.
        let spacing = max(empiricalQuantile(nearest, probability: 0.5),
                          0.25 * sqrt(spread.x * spread.y / Double(points.count)), 1e-9)
        let reach = maskDistance ?? 1.2 * spacing
        let bandwidth = max(1.2 * spacing, 1e-6)
        let margin = max(0.12 * max(spread.x, spread.y, 1e-9), 1.05 * reach)
        let step = (spread + 2 * margin) / Double(gridSize - 1)
        let origin = low - margin

        let membership = graph.componentMembership()
        let sets = Dictionary(grouping: points.indices) { membership[$0] }.sorted { $0.key < $1.key }
            .map { (component: $0.key, nodes: $0.value) }
        let hulls = sets.map { set in Self.hull(set.nodes.map { points[$0] }) }
        let polygons = clip.map { $0.map { ring in ring.map { SIMD2($0.longitude, $0.latitude) } } }

        let cells = concurrentRows(gridSize) { row in
            (0..<gridSize).map { column -> (component: Int, value: Double)? in
                let cell = origin + SIMD2(Double(column), Double(gridSize - 1 - row)) * step
                guard polygons.isEmpty || polygons.contains(where: { Self.isInside(cell, $0) }) else { return nil }
                let squared = points.map { point -> Double in
                    let offset = cell - point
                    return offset.x * offset.x + offset.y * offset.y
                }
                let near = sets.map { set in set.nodes.map { squared[$0] }.min() ?? .infinity }
                let distances = mask == .nodes ? near.map { sqrt($0) } : hulls.map { Self.distance(cell, toHull: $0) }
                guard let closest = distances.min(), closest <= reach else { return nil }
                // Where several components reach the cell equally, it belongs to the one with the nearest node.
                let candidates = sets.indices.filter { distances[$0] <= closest + 1e-9 }
                guard let own = candidates.min(by: { near[$0] < near[$1] }) else { return nil }
                let set = sets[own]
                if interpolation == .voronoi {
                    let node = set.nodes.min { squared[$0] < squared[$1] }
                    return node.map { (set.component, z[$0]) }
                }
                // Relative to the nearest node, so that cells far from every node don't underflow.
                var total = 0.0, weight = 0.0
                for node in set.nodes {
                    let w = exp(-0.5 * (squared[node] - near[own]) / (bandwidth * bandwidth))
                    total += w * z[node]
                    weight += w
                }
                return (set.component, total / weight)
            }
        }
        let corner = origin + step * Double(gridSize - 1) + step / 2
        guard let extent = RasterExtent(west: origin.x - step.x / 2, east: corner.x, south: origin.y - step.y / 2,
                                        north: corner.y),
              let raster = Raster(name: values == nil ? "S" : "Value", rows: gridSize, cols: gridSize, extent: extent,
                                  crs: .geographic(epsg: 4326),
                                  values: cells.map { $0.map { Float($0.value) } ?? .nan }) else { return nil }
        self.raster = raster
        components = cells.map { $0?.component }
    }

    // MARK: - Geometry

    /// The distance between two points.
    private static func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        let d = a - b
        return sqrt(d.x * d.x + d.y * d.y)
    }

    /// The convex hull of some points by Andrew's monotone chain, counterclockwise; fewer than three corners if they
    /// lie on a line.
    static func hull(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        let sorted = Set(points).sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        guard sorted.count > 2 else { return sorted }
        func chain(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
            var kept: [SIMD2<Double>] = []
            for point in points {
                while kept.count > 1 {
                    let a = kept[kept.count - 1] - kept[kept.count - 2], b = point - kept[kept.count - 2]
                    if a.x * b.y - a.y * b.x > 0 { break }
                    kept.removeLast()
                }
                kept.append(point)
            }
            return kept.dropLast()
        }
        return chain(sorted) + chain(sorted.reversed())
    }

    /// The distance from a point to a convex hull, 0 inside it.
    private static func distance(_ point: SIMD2<Double>, toHull hull: [SIMD2<Double>]) -> Double {
        if hull.count == 1 { return distance(point, hull[0]) }
        if hull.count > 2, isInside(point, [hull]) { return 0 }
        return hull.indices.map { i in
            let a = hull[i], side = hull[(i + 1) % hull.count] - a, offset = point - a
            let length = side.x * side.x + side.y * side.y
            let t = length > 0 ? min(1, max(0, (offset.x * side.x + offset.y * side.y) / length)) : 0
            return distance(point, a + t * side)
        }.min() ?? .infinity
    }

    /// Whether a point is inside a polygon, by the even–odd rule over its rings.
    private static func isInside(_ point: SIMD2<Double>, _ rings: [[SIMD2<Double>]]) -> Bool {
        var isInside = false
        for ring in rings {
            for i in ring.indices {
                let a = ring[i], b = ring[(i + 1) % ring.count]
                if (a.y > point.y) != (b.y > point.y),
                   point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x {
                    isInside.toggle()
                }
            }
        }
        return isInside
    }
}

/// Computes a grid's rows on several cores.
///
/// - Parameters:
///   - count: The number of rows.
///   - row: One row's cells.
/// - Returns: Every row's cells in order.
private func concurrentRows<Cell: Sendable>(_ count: Int, _ row: @Sendable (Int) -> [Cell]) -> [Cell] {
    var rows = [[Cell]](repeating: [], count: count)
    rows.withUnsafeMutableBufferPointer { buffer in
        nonisolated(unsafe) let slots = buffer
        DispatchQueue.concurrentPerform(iterations: count) { slots[$0] = row($0) }
    }
    return rows.flatMap { $0 }
}
