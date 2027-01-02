//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultNetwork.swift
//  DyerlabContract
//
//  A graph laid out by its own connections.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A graph laid out by its connections: nodes at positions that mean nothing by themselves, joined by lines.
public struct ResultNetwork: Equatable, Sendable {

    /// One node.
    public struct Node: Equatable, Sendable {
        /// Its name.
        public var name: String
        /// Its position across the page, in units that are the same both ways.
        public var x: Double
        /// Its position up the page.
        public var y: Double
        /// The number its circle shows, or `nil` if it has none.
        public var size: Double?

        /// Creates a node.
        ///
        /// - Parameters:
        ///   - name: Its name.
        ///   - x: Its position across the page.
        ///   - y: Its position up the page.
        ///   - size: The number its circle shows; one that isn't finite counts as missing (default none).
        public init(_ name: String, x: Double, y: Double, size: Double? = nil) {
            self.name = name
            self.x = x
            self.y = y
            self.size = size.flatMap { $0.isFinite ? $0 : nil }
        }
    }

    /// A line between two nodes, by name.
    public typealias Edge = ResultMap.Edge

    /// The nodes.
    public var nodes: [Node]
    /// The lines between them.
    public var edges: [Edge]
    /// What the circles' sizes show, or `nil` if they are all alike.
    public var sizeName: String?
    /// What the picture shows.
    public var caption: String

    /// The nodes as a table: `node`, `x`, `y` and the number shown by size.
    public var table: ResultTable {
        var columns = [FigureColumn(name: "node", values: .text(nodes.map(\.name))),
                       FigureColumn(name: "x", values: .numbers(nodes.map(\.x))),
                       FigureColumn(name: "y", values: .numbers(nodes.map(\.y)))]
        if let sizeName { columns.append(FigureColumn(name: sizeName, values: .numbers(nodes.map(\.size)))) }
        return ResultTable(columns, caption: caption)
    }

    /// How big the circles are.
    package var scale: CircleScale { CircleScale(sizeName == nil ? [] : nodes.map(\.size),
                                                       diameters: CircleScale.networkDiameters) }

    /// Creates a network.
    ///
    /// - Parameters:
    ///   - nodes: The nodes.
    ///   - edges: The lines between them.
    ///   - sizeName: What the circles' sizes show (default nothing: they are all alike).
    ///   - caption: What the picture shows (default nothing).
    public init(_ nodes: [Node], edges: [Edge], sizeName: String? = nil, caption: String = "") {
        self.nodes = nodes
        self.edges = edges
        self.sizeName = sizeName
        self.caption = caption
    }

    /// Creates a network from its table.
    ///
    /// - Parameters:
    ///   - table: The nodes, with the columns ``table`` has.
    ///   - edges: The lines between them.
    ///   - sizeName: The column shown by size, if there is one.
    /// - Returns: `nil` if the table has no names or positions.
    init?(_ table: ResultTable, edges: [Edge], sizeName: String?) {
        // The number shown by size comes last, and may be called "x" too.
        guard table.columns.count >= 3, case .text(let names) = table.columns[0].values,
              case .numbers(let x) = table.columns[1].values, case .numbers(let y) = table.columns[2].values,
              names.count == x.count, names.count == y.count else { return nil }
        var sizes: [Double?]?
        if sizeName != nil, table.columns.count > 3, case .numbers(let values) = table.columns[3].values,
           values.count == names.count { sizes = values }
        self.init(names.indices.compactMap { index in
            guard let x = x[index], let y = y[index] else { return nil }
            return Node(names[index] ?? "", x: x, y: y, size: sizes?[index])
        }, edges: edges, sizeName: sizeName, caption: table.caption)
    }
}
