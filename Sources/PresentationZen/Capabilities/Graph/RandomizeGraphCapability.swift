//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RandomizeGraphCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Makes a randomized copy of a graph.
public enum RandomizeGraphCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "randomize_graph", title: "Randomized graph",
        summary: "Makes a new graph with the same nodes and randomly rewired edges, for comparison.",
        synonyms: ["rewire", "null graph", "random network"], example: "Make a random graph with the same degrees",
        accepts: .graph, requirements: [DataRequirement(3, .nodes), DataRequirement(1, .edges)],
        parameters: [
            ParameterDescription("keep", "What the random graph keeps.", .choice([
                ParameterChoice("degrees", "Each node’s degree", synonyms: ["degree"]),
                ParameterChoice("edge_count", "Only the number of edges", synonyms: ["full", "nothing"]),
            ]), whenOmitted: .uses(.text("degrees"))), .seed,
        ], makes: .graph)

    /// Rewires the graph.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: What to keep, and the seed.
    ///   - context: The graph's name.
    /// - Returns: The new graph.
    /// - Throws: A ``RequestProblem`` if it can't be rewired.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let keepsDegrees = arguments.text("keep") != "edge_count"
        guard let graph = RandomizeGraph(graph: input.makeGraph(), mode: keepsDegrees ? .degree : .full,
                                         seed: arguments.integer("seed")) else {
            throw RequestProblem("The graph can’t be rewired.")
        }
        return CapabilityOutput(ResultDocument("Randomized graph", [
            .text("\(graph.nodes.count.reportText) nodes and \(graph.undirectedEdgeList().count.reportText) edges, "
                  + (keepsDegrees ? "each node keeping its degree." : "unweighted, placed at random.")),
        ]), dataset: DerivedDataset(name: "\(context.datasetName) randomized", content: GraphSnapshot(graph)))
    }
}
