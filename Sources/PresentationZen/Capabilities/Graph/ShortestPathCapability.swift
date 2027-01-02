//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ShortestPathCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Finds the shortest path between two nodes.
public enum ShortestPathCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "shortest_path", title: "Shortest path", summary: "The shortest route through the graph between two nodes.",
        synonyms: ["route", "path between"], example: "What is the path from BaC to SenBas?", accepts: .graph,
        requirements: [DataRequirement(2, .nodes)],
        parameters: [ParameterDescription("from", "The node to start at.", .names(.nodes)),
                     ParameterDescription("to", "The node to reach.", .names(.nodes))])

    /// Finds the path.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The two nodes.
    ///   - context: The graph's name.
    /// - Returns: The path and its length.
    /// - Throws: A ``RequestProblem`` if there is none.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let from = arguments.text("from") ?? "", to = arguments.text("to") ?? ""
        guard from != to else { throw RequestProblem(parameter: "to", "Give two different nodes.") }
        guard let path = GraphPaths(graph: input.makeGraph())?.paths.first(where: {
            Set([$0.from, $0.to]) == Set([from, to])
        }) else { throw RequestProblem("No path joins \(from) and \(to): they are in different components.") }
        let nodes = path.from == from ? path.nodes : path.nodes.reversed()
        return CapabilityOutput(ResultDocument("Path from \(from) to \(to)", [
            .text("\(nodes.joined(separator: " → ")). \(path.steps) step\(path.steps == 1 ? "" : "s"), "
                  + "total weight "
                  + "\(ResultTable.text(path.geneticDistance)).\n\nWhere two paths tie for shortest, one is given."),
        ]))
    }
}
