//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphSnapshot+Parts.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import PopulationGenetics
import PresentationZen

/// A graph as columns: its `nodes`, their `node_attributes`, and its `edges`, which name nodes by id.
extension GraphSnapshot {

    /// The graph's columns.
    var parts: [StoredPart] {
        let texts = Set(nodes.flatMap(\.categoricalAttributes.keys)).sorted()
        let numbers = Set(nodes.flatMap(\.continuousAttributes.keys)).sorted()
        return [
            StoredPart(name: "nodes", columns: [
                FigureColumn(name: "id", values: .text(nodes.map(\.id.uuidString))),
                FigureColumn(name: "name", values: .text(nodes.map(\.name))),
                FigureColumn(name: "size", values: .numbers(nodes.map(\.size))),
                FigureColumn(name: "latitude", values: .numbers(nodes.map(\.latitude))),
                FigureColumn(name: "longitude", values: .numbers(nodes.map(\.longitude))),
            ]),
            StoredPart(name: "node_attributes", columns: texts.map { name in
                FigureColumn(name: name, values: .text(nodes.map { $0.categoricalAttributes[name] }))
            } + numbers.map { name in
                FigureColumn(name: name, values: .numbers(nodes.map { $0.continuousAttributes[name] }))
            }),
            StoredPart(name: "edges", columns: [
                FigureColumn(name: "from", values: .text(edges.map(\.fromNode.uuidString))),
                FigureColumn(name: "to", values: .text(edges.map(\.toNode.uuidString))),
                FigureColumn(name: "weight", values: .numbers(edges.map(\.weight))),
            ]),
        ].filter { !$0.columns.isEmpty }
    }

    /// Reads a graph from its columns.
    ///
    /// - Parameter parts: The parts, as ``parts`` gives them.
    /// - Returns: `nil` if one is missing or they don't fit together.
    init?(parts: [StoredPart]) {
        func column(_ part: String, _ name: String) -> FigureColumn.Values? {
            parts.first { $0.name == part }?.columns.first { $0.name == name }?.values
        }
        func texts(_ part: String, _ name: String) -> [String]? {
            if case .text(let values) = column(part, name) { values.compactMap(\.self) } else { nil }
        }
        func numbers(_ part: String, _ name: String) -> [Double?]? {
            if case .numbers(let values) = column(part, name) { values } else { nil }
        }
        guard let ids = texts("nodes", "id")?.compactMap(UUID.init(uuidString:)), let names = texts("nodes", "name"),
              let sizes = numbers("nodes", "size"), let latitudes = numbers("nodes", "latitude"),
              let longitudes = numbers("nodes", "longitude"),
              let from = texts("edges", "from")?.compactMap(UUID.init(uuidString:)),
              let to = texts("edges", "to")?.compactMap(UUID.init(uuidString:)),
              let weights = numbers("edges", "weight"), Set(ids).count == ids.count,
              Set([ids.count, names.count, sizes.count, latitudes.count, longitudes.count]).count == 1,
              Set([from.count, to.count, weights.count]).count == 1,
              Set(from + to).isSubset(of: ids) else { return nil }
        var nodes = ids.indices.map { index in
            NodeRecord(id: ids[index], name: names[index], size: sizes[index] ?? 0, latitude: latitudes[index],
                       longitude: longitudes[index])
        }
        for attribute in parts.first(where: { $0.name == "node_attributes" })?.columns ?? [] {
            guard attribute.values.count == nodes.count else { return nil }
            switch attribute.values {
            case .text(let values):
                for i in nodes.indices { nodes[i].categoricalAttributes[attribute.name] = values[i] }
            case .numbers(let values):
                for i in nodes.indices { nodes[i].continuousAttributes[attribute.name] = values[i] }
            case .dates: continue
            }
        }
        self.init(nodes: nodes, edges: from.indices.map {
            EdgeRecord(fromNode: from[$0], toNode: to[$0], weight: weights[$0] ?? .nan)
        })
    }
}
