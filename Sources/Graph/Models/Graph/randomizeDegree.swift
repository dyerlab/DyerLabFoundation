//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  randomizeDegree.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Rewires a graph's edges while every node keeps its degree.
///
/// - Parameters:
///   - graph: The graph, whose edges are taken as undirected.
///   - rng: The generator, advanced in place.
/// - Returns: The rewired graph. It doesn't currently return `nil`.
func randomizeDegree(_ graph: Graph, using rng: inout RMersenneTwister) -> Graph? {
    // R (gstudio >= 1.15): igraph::rewire(graph, keeping_degseq(loops = FALSE,
    // niter = 10 * ecount)). A functional port of that degree-preserving
    // edge-swap (Maslov-Sneppen) chain, not an RNG-exact one: the same seed does
    // not reproduce igraph's draws, but the chain — and so the null it samples —
    // is the same.
    let names = graph.nodes.map { $0.name }
    let indexOf = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })

    // Edges as vertex-index pairs, lower index first (igraph's canonical
    // undirected orientation). Swaps rewrite these slots in place, so edge order
    // is preserved, as in igraph.
    var edges: [(Int, Int)] = graph.undirectedEdgeList().compactMap { edge in
        guard let a = indexOf[edge.from], let b = indexOf[edge.to] else { return nil }
        return (min(a, b), max(a, b))
    }
    let edgeCount = edges.count

    func key(_ u: Int, _ v: Int) -> Int { min(u, v) * names.count + max(u, v) }
    var present = Set(edges.map { key($0.0, $0.1) })

    if edgeCount >= 2 {
        for _ in 0..<(10 * edgeCount) {
            // Two distinct edges, uniformly.
            let first = rng.unifIndex(edgeCount)
            var second = rng.unifIndex(edgeCount - 1)
            if second >= first { second += 1 }

            let (a, b) = edges[first]
            var (c, d) = edges[second]
            // Either pairing, (a,d)+(c,b) or (a,c)+(b,d), with equal probability.
            if rng.unifRand() < 0.5 { swap(&c, &d) }

            // Reject swaps that would create a self-loop or a multi-edge.
            if a == d || c == b { continue }
            if present.contains(key(a, d)) || present.contains(key(c, b)) { continue }

            present.remove(key(a, b))
            present.remove(key(c, d))
            present.insert(key(a, d))
            present.insert(key(c, b))
            edges[first] = (min(a, d), max(a, d))
            edges[second] = (min(c, b), max(c, b))
        }
    }

    // Original vertex set and order; swapped edges carry no meaningful weight,
    // so the result is a bare (unit-weight) topology, as in R.
    let newNodes = graph.nodes.map { source -> Node in
        let copy = Node(name: source.name, size: source.size, color: source.color,
                        categoricalAttributes: source.categoricalAttributes,
                        continuousAttributes: source.continuousAttributes)
        if let coordinate = source.coordinate { copy.coordinate = coordinate }
        return copy
    }
    let newEdges = edges.map { Edge(fromNode: newNodes[$0.0], toNode: newNodes[$0.1], weight: 1.0) }
    return Graph(nodes: newNodes, edges: newEdges)
}
