//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSnapshot+Decoratable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

extension GraphSnapshot: Decoratable {

    /// The graph with a table's facts on its nodes: coordinates, and every other column as an attribute.
    ///
    /// - Parameter table: The facts, with a column of node names.
    /// - Returns: The graph, and what was added.
    /// - Throws: A `RequestProblem` if the table names no node, or its coordinates can't be used.
    public func decorated(with table: DecorationTable) throws -> (dataset: GraphSnapshot, report: ResultDocument) {
        let subject = DecorationSubject("nodes", names: nodes.map(\.name), headings: [
            "node", "nodes", "name", "population", "populations", "pop", "site", "location", "locality", "stratum",
        ])
        guard let match = table.match([subject]) else {
            throw RequestProblem("No column of the table has the names of this graph’s nodes, such as "
                                 + "“\(nodes.first?.name ?? "")”.")
        }
        var result = self, added: [String] = [], replaced: [String] = []
        var skipped: [(column: String, reason: String)] = []
        let (latitudes, longitudes) = try match.coordinates()
        let places = [match.column(DecorationMatch.latitudes), match.column(DecorationMatch.longitudes)]
            .compactMap(\.self)
        if !latitudes.isEmpty {
            added += places
            if nodes.contains(where: { latitudes[$0.name] != nil && $0.latitude != nil }) { replaced += places }
            for index in nodes.indices {
                guard let latitude = latitudes[nodes[index].name] else { continue }
                result.nodes[index].latitude = latitude
                result.nodes[index].longitude = longitudes[nodes[index].name]
            }
        }
        for column in match.columns where !places.contains(column) {
            guard let values = match.values(column) else {
                skipped.append((column, "it is empty, or rows for the same node disagree"))
                continue
            }
            let had = nodes.contains {
                $0.continuousAttributes[column] != nil || $0.categoricalAttributes[column] != nil
            }
            if had { replaced.append(column) }
            added.append(column)
            for index in nodes.indices {
                let name = nodes[index].name
                switch values {
                case .numbers(let numbers):
                    guard let number = numbers[name] else { continue }
                    result.nodes[index].categoricalAttributes[column] = nil
                    result.nodes[index].continuousAttributes[column] = number
                case .text(let texts):
                    guard let text = texts[name] else { continue }
                    result.nodes[index].continuousAttributes[column] = nil
                    result.nodes[index].categoricalAttributes[column] = text
                }
            }
        }
        return (result, try match.report(added: added, replaced: replaced, skipped: skipped, table: result.nodeTable()))
    }

    /// What each node carries, as a table.
    ///
    /// - Parameters:
    ///   - first: The attributes to put before the others, which are in order of name (default none).
    ///   - caption: What to say about it (default none).
    /// - Returns: A row for each node: its name, text, coordinates and numbers.
    package func nodeTable(first: [String] = [], caption: String = "What the nodes carry.") -> ResultTable {
        let texts = Set(nodes.flatMap(\.categoricalAttributes.keys)).sorted()
        let numbers = Set(nodes.flatMap(\.continuousAttributes.keys))
        let ordered = first.filter(numbers.contains) + numbers.subtracting(first).sorted()
        return ResultTable([FigureColumn(name: "node", values: .text(nodes.map(\.name)))] + texts.map { name in
            FigureColumn(name: name, values: .text(nodes.map { $0.categoricalAttributes[name] }))
        } + [FigureColumn(name: "latitude", values: .numbers(nodes.map(\.latitude))),
             FigureColumn(name: "longitude", values: .numbers(nodes.map(\.longitude)))] + ordered.map { name in
            FigureColumn(name: name, values: .numbers(nodes.map { $0.continuousAttributes[name] }))
        }, caption: caption)
    }
}
