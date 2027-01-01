//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Path.swift
//  Graph
//
//  Created by Rodney Dyer on 2025.05.21.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// A path through a graph from a source to a destination.
///
/// Represents the shortest path between two nodes, including the sequence of nodes
/// traversed and the total distance.
///
/// Typically created by graph algorithms like Dijkstra's shortest path.
///
/// ## Example
/// ```swift
/// if let path = graph.shortestPath(from: "A", to: "C") {
///     print("Distance:", path.distance)
///     print("Route:", path.sequence.map { $0.name })
/// }
/// ```
public struct Path: Identifiable, Hashable, CustomStringConvertible {
    /// Unique identifier for the path.
    public var id: UUID

    /// The starting node.
    public var source: Node

    /// The ending node.
    public var destination: Node

    /// Ordered sequence of nodes from source to destination (inclusive).
    public var sequence: [Node]

    /// Total distance along the path (sum of edge weights).
    public var distance: Double

    /// Creates an empty path between two nodes, with no sequence and zero distance.
    ///
    /// - Parameters:
    ///   - source: The starting node.
    ///   - destination: The ending node.
    public init(source: Node, destination: Node) {
        self.id = UUID()
        self.source = source
        self.destination = destination
        self.sequence = []
        self.distance = 0.0
    }

    /// Whether two values are the same path, by ``id``.
    ///
    /// - Parameters:
    ///   - lhs: A path.
    ///   - rhs: Another path.
    /// - Returns: Whether their identifiers are the same.
    public static func == (lhs: Path, rhs: Path) -> Bool {
        lhs.id == rhs.id
    }

    /// Hashes the path by its ``id``.
    ///
    /// - Parameter hasher: The hasher.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    /// The path's ends, distance and nodes in order, for printing.
    public var description: String {
        var ret = "\(source.name) -> \(destination.name); dist=\(distance); path = "
        for node in sequence {
            if node != sequence.first! {
                ret += " -> \(node.name)"
            } else {
                ret += "\(node.name)"
            }
        }
        return ret
    }

}
