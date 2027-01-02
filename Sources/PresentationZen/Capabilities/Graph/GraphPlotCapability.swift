//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphPlotCapability.swift
//  PresentationZen
//
//  Draws a graph by its own connections, not on a map.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph

/// Draws a graph in its own space with a Kamada–Kawai layout, its nodes sized by a number they carry.
public enum GraphPlotCapability: Capability {

    /// The moves allowed for each node. The layout stops sooner, once it is at rest.
    private static let movesPerNode = 500

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "graph_plot", title: "Graph plot",
        summary: "Draws the graph as a network, laid out by its connections (Kamada–Kawai): nodes joined by "
            + "short paths are close together. It needs no coordinates.",
        isNotFor: "Showing where the nodes are: use graph_map.",
        synonyms: ["plot the graph", "draw the network", "show the graph", "network layout", "graph space", "topology"],
        example: "Plot the graph", accepts: .graph, requirements: [DataRequirement(1, .nodes)],
        parameters: [GraphMapCapability.size])

    /// Lays the graph out.
    ///
    /// - Parameters:
    ///   - input: The graph.
    ///   - arguments: What the sizes show.
    ///   - context: The graph's name.
    /// - Returns: A network.
    /// - Throws: `KamadaKawaiError` if the graph can't be laid out even with every edge equally long.
    public static func perform(_ input: GraphSnapshot, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let size = arguments.text("size") ?? "node_size", graph = input.makeGraph()
        var solver: KamadaKawaiSolver, notes: [ResultNote] = []
        let budget = movesPerNode * max(input.nodes.count, 1)
        do {
            solver = try KamadaKawaiSolver(graph: graph, maxIterations: budget)
        } catch {
            solver = try KamadaKawaiSolver(graph: graph, weighting: .unweighted, maxIterations: budget)
            notes.append(.warning("Some edge weights aren’t positive, so every edge counts as equally long in the "
                                  + "layout."))
        }
        solver.run()
        let positions = ComponentPacking.pack(solver.positions, parts: parts(of: input))
        let nodes = zip(input.nodes, positions).map { node, place in
            ResultNetwork.Node(node.name, x: place.x, y: place.y,
                               size: size == "node_size" ? node.size : node.continuousAttributes[size])
        }
        let edges = graph.undirectedEdgeList().map { ResultNetwork.Edge(from: $0.from, to: $0.to) }
        let network = ResultNetwork(nodes, edges: edges, sizeName: size == "node_size" ? "node size" : size,
                                    caption: ResultMap.caption(
            "Nodes are placed by a Kamada–Kawai layout, so that distances on the page are close to those along the "
                + "graph’s shortest paths. Every edge is drawn a little longer than its weight, so that short "
                + "ones show. Only distances mean anything: not directions, nor how far apart separate "
                + "parts are", size: GraphMapCapability.sizeWords(size)))
        let unsized = nodes.filter { $0.size == nil }.map(\.name)
        if !unsized.isEmpty {
            notes.append(.result("Drawn pale because they have no \(network.sizeName ?? "value"): "
                                 + "\(unsized.joined(separator: ", "))."))
        }
        return CapabilityOutput(ResultDocument("Plot of \(context.datasetName)", [.network(network)], notes: notes))
    }

    /// The nodes that paths join, by index.
    private static func parts(of graph: GraphSnapshot) -> [[Int]] {
        let index = Dictionary(uniqueKeysWithValues: graph.nodes.enumerated().map { ($1.id, $0) })
        var neighbors = [[Int]](repeating: [], count: graph.nodes.count)
        for edge in graph.edges {
            guard let from = index[edge.fromNode], let to = index[edge.toNode] else { continue }
            neighbors[from].append(to)
            neighbors[to].append(from)
        }
        var isSeen = [Bool](repeating: false, count: graph.nodes.count), parts: [[Int]] = []
        for start in graph.nodes.indices where !isSeen[start] {
            var part = [start], next = 0
            isSeen[start] = true
            while next < part.count {
                for node in neighbors[part[next]] where !isSeen[node] {
                    isSeen[node] = true
                    part.append(node)
                }
                next += 1
            }
            parts.append(part)
        }
        return parts
    }
}
