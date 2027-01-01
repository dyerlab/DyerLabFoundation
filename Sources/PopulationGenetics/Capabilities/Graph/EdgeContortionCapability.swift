//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import PresentationZen

/// Compares edges with their physical length.
public enum EdgeContortionCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "edge_contortion", title: "Edge contortion",
        summary: "Which edges of a population graph are genetically longer (possible barriers) or shorter (possible "
            + "corridors or long-distance dispersal) than their physical length implies.",
        synonyms: ["barriers", "corridors", "compressed and extended edges"],
        example: "Where are the barriers to gene flow?",
        accepts: .graph, requirements: [DataRequirement(3, .locatedNodes), DataRequirement(1, .edges)],
        parameters: [ParameterDescription("reference", "What each edge is compared with.", .choice([
            ParameterChoice("isolation", "The graph’s isolation by graph distance line"),
            ParameterChoice("typical_edge", "The graph’s typical edge"),
        ]), whenOmitted: .uses(.text("isolation")))])

    /// Measures the edges.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: The reference.
    ///   - context: The graph's name.
    /// - Returns: A table with a row per edge.
    /// - Throws: A `RequestProblem` if too few located nodes are connected.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let reference: ContortionReference = arguments.text("reference") == "typical_edge" ? .typicalEdge
            : .isolationByGraphDistance
        guard let result = EdgeContortions(graph: input.makeGraph(), distances: input.greatCircleDistances(),
                                           reference: reference) else {
            throw RequestProblem("Too few located nodes are connected.")
        }
        let edges = result.edges.sorted { ($0.contortion ?? -.infinity) > ($1.contortion ?? -.infinity) }
        let table = ResultTable([
            FigureColumn(name: "from", values: .text(edges.map(\.from))),
            FigureColumn(name: "to", values: .text(edges.map(\.to))),
            FigureColumn(name: "weight", values: .numbers(edges.map(\.weight))),
            FigureColumn(name: "km", values: .numbers(edges.map(\.distance))),
            FigureColumn(name: "contortion", values: .numbers(edges.map(\.contortion))),
        ], caption: "Contortion is a log ratio: above 0 the edge is genetically longer than expected (compressed), "
            + "below 0 shorter (extended). Blank where a node has no coordinates.")
        return CapabilityOutput(ResultDocument("Edge contortion", [.table(table)]))
    }
}
