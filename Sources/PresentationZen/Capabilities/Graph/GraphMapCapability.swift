//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphMapCapability.swift
//  PresentationZen
//
//  Draws a graph on a map.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Draws a graph on a map, its nodes sized by a number they carry.
public enum GraphMapCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_map", title: "Graph map",
        summary: "Draws the graph on a map, its nodes at their coordinates and sized by a number they carry.",
        isNotFor: "Showing how the nodes are connected, without geography: use graph_plot.",
        synonyms: ["map", "network map"], example: "Draw it on a map", accepts: .graph,
        requirements: [DataRequirement(1, .locatedNodes)],
        parameters: [size])

    /// What the nodes' sizes show, here and in ``GraphPlotCapability``.
    static let size = ParameterDescription("size", "What the nodes’ sizes show.", .choiceOrName([
        ParameterChoice("node_size", "The size stored with each node; in a population graph, the genetic variance "
                        + "within the population", synonyms: ["variance"]),
    ], .nodeNumbers), whenOmitted: .uses(.text("node_size")))

    /// What the sizes show, for a caption.
    ///
    /// - Parameter size: The option's value.
    /// - Returns: The words.
    static func sizeWords(_ size: String) -> String {
        size == "node_size"
            ? "node size, which in a population graph is the genetic variance within the population" : size
    }

    /// Draws the map.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: What the sizes show.
    ///   - context: The graph's name.
    /// - Returns: A map.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let size = arguments.text("size") ?? "node_size"
        var places: [ResultMap.Place] = [], unlocated: [String] = []
        for node in input.nodes {
            guard let latitude = node.latitude, let longitude = node.longitude else {
                unlocated.append(node.name)
                continue
            }
            places.append(ResultMap.Place(node.name, latitude: latitude, longitude: longitude,
                                          size: size == "node_size" ? node.size : node.continuousAttributes[size]))
        }
        let edges = input.makeGraph().undirectedEdgeList().map { ResultMap.Edge(from: $0.from, to: $0.to) }
        let map = ResultMap(places, edges: edges, sizeName: size == "node_size" ? "node size" : size,
                            caption: ResultMap.caption("Nodes are at their coordinates", size: sizeWords(size)))
        return CapabilityOutput(ResultDocument("Map of \(context.datasetName)", [.map(map)],
                                               notes: map.notes(unlocated: unlocated)))
    }
}
