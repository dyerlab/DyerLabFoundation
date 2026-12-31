//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetFact.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// Something a dataset has a number of, or names for. Open, so a module can add its own with a `static let`.
public struct DatasetFact: RawRepresentable, Hashable, Codable, Sendable, CodingKeyRepresentable {
    /// The fact's name: plural and lower case, with underscores for spaces.
    public let rawValue: String

    /// Creates a fact.
    ///
    /// - Parameter rawValue: Its name.
    public init(rawValue: String) { self.rawValue = rawValue }

    /// The name as it reads in a sentence.
    public var title: String { rawValue.replacingOccurrences(of: "_", with: " ") }

    /// A graph's nodes.
    public static let nodes = DatasetFact(rawValue: "nodes")
    /// A graph's edges.
    public static let edges = DatasetFact(rawValue: "edges")
    /// Nodes with coordinates.
    public static let locatedNodes = DatasetFact(rawValue: "located_nodes")
    /// Numbers the nodes carry, such as a diversity or an elevation.
    public static let nodeNumbers = DatasetFact(rawValue: "node_numbers")
    /// A table's rows.
    public static let rows = DatasetFact(rawValue: "rows")
    /// A table's columns.
    public static let columns = DatasetFact(rawValue: "columns")
    /// A table's columns of numbers.
    public static let numericColumns = DatasetFact(rawValue: "numeric_columns")
}
