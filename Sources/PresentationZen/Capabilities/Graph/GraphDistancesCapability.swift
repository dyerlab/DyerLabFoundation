//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphDistancesCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Measures shortest-path distances through a graph.
public enum GraphDistancesCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_distances", title: "Graph distances",
        summary: "Shortest-path distance through the graph between every pair of nodes, as a new distance-matrix "
            + "dataset. In a population graph this is conditional genetic distance (cGD).",
        isNotFor: "The route between two nodes: use shortest_path.",
        synonyms: ["cGD", "conditional genetic distance", "path lengths"], example: "Compute cGD between all nodes",
        accepts: .graph, requirements: [DataRequirement(2, .nodes)], makes: .table)

    /// Measures the distances.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: None.
    ///   - context: The graph's name.
    /// - Returns: A summary, and the matrix as a dataset.
    /// - Throws: A ``RequestProblem`` if the graph is too large or its names repeat.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        guard input.nodes.count <= DistanceMatrixReport.maximumSize else {
            throw DistanceMatrixReport.tooLarge(input.nodes.count)
        }
        let graph = input.makeGraph(), distances = graph.weightedDistanceMatrix()
        return try DistanceMatrixReport.output(
            title: "Graph distances", names: graph.nodes.map(\.name),
            values: graph.nodes.indices.map { distances.getRow(r: $0) },
            description: "Shortest-path distance, in edge weight. Nodes in different components are infinitely far "
                + "apart.",
            dataset: "\(context.datasetName) distances")
    }
}
