//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphCongruenceCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix

/// Compares two graphs.
public enum GraphCongruenceCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_congruence", title: "Graph congruence",
        summary: "Whether two graphs on the same nodes agree: the edges they share, and the correlation of their "
            + "shortest-path distances.",
        synonyms: ["compare graphs", "shared topology"], example: "Are the plant and pollinator graphs congruent?",
        accepts: .graph, requirements: [DataRequirement(3, .nodes)],
        parameters: [ParameterDescription("other", "The graph to compare with. Nodes are matched by name.",
                                          .dataset(.graph))])

    /// Compares the graphs.
    ///
    /// - Parameters:
    ///   - input: One graph.
    ///   - arguments: None.
    ///   - context: The other graph.
    /// - Returns: The test, and the shared edges.
    /// - Throws: A ``RequestProblem`` if too few nodes are shared.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        guard let other = context.others["other"] as? GraphSnapshot else {
            throw RequestProblem(parameter: "other", "Give another graph.")
        }
        let first = input.makeGraph(), second = other.makeGraph()
        guard let test = TestCongruence(first, second) else {
            throw RequestProblem("The graphs share too few connected nodes to compare.")
        }
        let shared = CongruenceTopology(first, second)
        let rows: [(String, Double)] = [
            ("shared nodes", Double(shared.nodes.count)), ("shared edges", Double(shared.undirectedEdgeList().count)),
            ("edges in the first", Double(first.undirectedEdgeList().count)),
            ("edges in the second", Double(second.undirectedEdgeList().count)),
            ("correlation of distances", test.correlation), ("t", test.statistic),
            ("degrees of freedom", Double(test.df)), ("P", test.pValue),
        ]
        let table = ResultTable(statistics: rows,
                                caption: "What the graphs share, and the correlation of their distances.")
        return CapabilityOutput(ResultDocument(
            "Graph congruence", [.table(table)],
            methods: "The congruence of the two graphs was tested by the Pearson correlation of their shortest-path "
                + "distances, over the \(test.n.reportText) pairs of shared nodes connected in both, as gstudio’s "
                + "test_congruence() does. P is two-sided, from Student’s t.",
            results: "The distances in the two graphs have a correlation of \(AnalysisReport.number(test.correlation)) "
                + "(\(AnalysisReport.pValue(test.pValue))).",
            // Pairs that share a node aren't independent.
            notes: [.warning("P treats the pairs of nodes as independent, though each node is in many of them, so it "
                             + "is too small. In simulated pairs of unrelated graphs with 16 nodes, it was 0.05 or "
                             + "less in 17% of them.")]))
    }
}
