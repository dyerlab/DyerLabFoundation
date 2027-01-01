//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CongruenceTopology.swift
//  Graph
//
//  Direct ports of gstudio's `congruence_topology()` and `test_congruence()` —
//  the shared-edge topology of two graphs, and a Pearson correlation test
//  between their shortest-path distance structures.
//  See `~/Coding/gstudio/R/congruence_topology.R` and `test_congruence.R`.
//
//  Created by Rodney Dyer on 2026.09.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// The congruence (shared-edge) topology of two graphs — a port of gstudio's
/// `congruence_topology()`.
///
/// The result contains the nodes present in **both** graphs (in `graph1`'s
/// order) and an unweighted, undirected edge for every pair connected in both.
///
/// Node attributes of both parents are carried over as gstudio 1.15 does: an attribute found in only one graph is
/// copied, one found in both with the same values on the shared nodes is copied once, and one whose values differ
/// is kept from both as `<name>.1` and `<name>.2`. Continuous values agree within R's `all.equal()` tolerance
/// (1.5 × 10⁻⁸, relative). Size, colour and coordinate come from `graph1` (the coordinate from `graph2` when
/// `graph1` has none); sizes that differ are also kept as the continuous attributes `size.1` and `size.2`.
///
/// Non-overlapping nodes are dropped silently (gstudio emits a warning); if the
/// two node sets differ, interpret the result with care.
///
/// - Parameters:
///   - graph1: The reference graph; node order and node properties come from it.
///   - graph2: The graph to intersect with.
/// - Returns: The shared-edge graph.
public func CongruenceTopology(_ graph1: Graph, _ graph2: Graph) -> Graph {
    let names2 = Set(graph2.nodes.map { $0.name })
    let common = graph1.nodes.map { $0.name }.filter { names2.contains($0) }
    let commonSet = Set(common)
    let adjacency2 = graph2.undirectedAdjacency()

    let first = common.map { graph1.node(name: $0) }
    let second = common.map { graph2.node(name: $0) }
    var continuous = mergedAttributes(first.map { $0?.continuousAttributes }, second.map { $0?.continuousAttributes },
                                      same: { a, b in abs(a - b) <= 1.5e-8 * max(abs(a), 1e-300) })
    let sizes1 = first.map { $0?.size }, sizes2 = second.map { $0?.size }
    if !zip(sizes1, sizes2).allSatisfy({ $0 == $1 }) {
        for i in common.indices {
            if let size = sizes1[i] { continuous[i]["size.1"] = size }
            if let size = sizes2[i] { continuous[i]["size.2"] = size }
        }
    }
    let categorical = mergedAttributes(first.map { $0?.categoricalAttributes },
                                       second.map { $0?.categoricalAttributes }, same: ==)

    let newNodes = common.indices.map { i -> Node in
        let source = first[i]
        let copy = Node(name: common[i], size: source?.size ?? 1.0, color: source?.color ?? .red,
                        categoricalAttributes: categorical[i], continuousAttributes: continuous[i])
        if let coordinate = source?.coordinate ?? second[i]?.coordinate { copy.coordinate = coordinate }
        return copy
    }
    let nodeByName = Dictionary(uniqueKeysWithValues: newNodes.map { ($0.name, $0) })

    var edges: [Edge] = []
    for edge in graph1.undirectedEdgeList()
    where commonSet.contains(edge.from) && commonSet.contains(edge.to) {
        guard adjacency2[edge.from]?[edge.to] != nil else { continue }
        guard let from = nodeByName[edge.from], let to = nodeByName[edge.to] else { continue }
        edges.append(Edge(fromNode: from, toNode: to, weight: 1.0))
    }

    return Graph(nodes: newNodes, edges: edges)
}
