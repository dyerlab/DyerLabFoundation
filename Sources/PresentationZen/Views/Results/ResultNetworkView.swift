//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultNetworkView.swift
//  PresentationZen
//
//  Draws a graph laid out by its own connections.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A graph laid out by its connections, with what the sizes of its nodes show.
public struct ResultNetworkView: View {

    /// The most nodes that are labelled unless asked for.
    private static let labelLimit = 60
    /// The room around the nodes, for the largest circles and their names, in points.
    nonisolated private static let margin = 24.0

    /// The graph.
    public let network: ResultNetwork

    /// Whether the nodes' names are shown.
    @State private var isLabelled: Bool
    /// Whether this is a picture, which has no controls.
    private let isPicture: Bool

    /// Creates the view.
    ///
    /// - Parameter network: The graph.
    public init(_ network: ResultNetwork) {
        self.init(network, isPicture: false)
    }

    /// Creates the view, or a picture of it without controls.
    ///
    /// - Parameters:
    ///   - network: The network.
    ///   - isPicture: Whether to leave out the controls.
    ///   - isLabelled: Whether the nodes' names show, or `nil` to show them if there is room.
    init(_ network: ResultNetwork, isPicture: Bool, isLabelled: Bool? = nil) {
        self.network = network
        self.isPicture = isPicture
        _isLabelled = State(initialValue: isLabelled ?? (network.nodes.count <= Self.labelLimit))
    }

    /// The graph, what the sizes mean, and whether names show.
    public var body: some View {
        VStack(alignment: .leading) {
            if isPicture {
                GeometryReader { drawing(in: $0.size) }
            } else {
                GeometryReader { drawing(in: $0.size) }
                    .frame(height: 480)
                    .figurePicture {
                        // As it is on screen, with the names or without.
                        ResultNetworkView(network, isPicture: true, isLabelled: isLabelled).padding(8).pngData(.figure)
                    }
            }
            HStack {
                MapSizeLegend(name: network.sizeName, scale: network.scale)
                Spacer()
                if !isPicture {
                    Toggle("Names", isOn: $isLabelled)
                }
            }
        }
    }

    /// The edges, nodes and names at a size.
    private func drawing(in size: CGSize) -> some View {
        let places = Self.places(network.nodes, in: size), scale = network.scale
        let byName = Dictionary(zip(network.nodes.map(\.name), places)) { first, _ in first }
        // The largest circle first, so that none hides a smaller one.
        let order = network.nodes.indices.sorted {
            scale.diameter(for: network.nodes[$0].size) > scale.diameter(for: network.nodes[$1].size)
        }
        return ZStack {
            Path { path in
                for edge in network.edges {
                    guard let from = byName[edge.from], let to = byName[edge.to] else { continue }
                    path.move(to: from)
                    path.addLine(to: to)
                }
            }
            .stroke(.gray.opacity(0.5), lineWidth: 1)
            ForEach(order, id: \.self) { index in
                marker(network.nodes[index], diameter: scale.diameter(for: network.nodes[index].size))
                    .position(places[index])
            }
        }
    }

    /// A node's circle, pale if its value isn't known.
    private func marker(_ node: ResultNetwork.Node, diameter: Double) -> some View {
        let isMissing = network.sizeName != nil && node.size == nil
        return Circle()
            .fill(.blue.opacity(isMissing ? 0.15 : 0.7))
            .stroke(isMissing ? .blue : .white, lineWidth: 1)
            .frame(width: diameter, height: diameter)
            .help(network.sizeName.map { "\(node.name): \($0) \(node.size.map(ResultTable.text) ?? "missing")" }
                  ?? node.name)
            .overlay(alignment: .top) {
                if isLabelled {
                    Text(node.name)
                        .font(.caption2)
                        .fixedSize()
                        .offset(y: -12)
                        .allowsHitTesting(false)
                }
            }
    }

    /// Where the nodes go, scaled alike both ways to fill the space, and centered.
    ///
    /// - Parameters:
    ///   - nodes: The nodes.
    ///   - size: The space.
    /// - Returns: A point for each node.
    nonisolated static func places(_ nodes: [ResultNetwork.Node], in size: CGSize) -> [CGPoint] {
        let x = nodes.map(\.x), y = nodes.map(\.y)
        guard let left = x.min(), let right = x.max(), let bottom = y.min(), let top = y.max() else { return [] }
        let width = max(size.width - 2 * margin, 1), height = max(size.height - 2 * margin, 1)
        let scale = min(right > left ? width / (right - left) : .infinity,
                        top > bottom ? height / (top - bottom) : .infinity)
        let step = scale.isFinite ? scale : 0
        return nodes.map {
            CGPoint(x: size.width / 2 + ($0.x - (left + right) / 2) * step,
                    y: size.height / 2 - ($0.y - (bottom + top) / 2) * step)
        }
    }
}

// MARK: - Previews

#Preview {
    ResultNetworkView(ResultNetwork([
        .init("La Paz", x: 0, y: 0, size: 0.41), .init("Loreto", x: 1, y: 1), .init("Mulegé", x: 2, y: 0, size: 0.72),
    ], edges: [.init(from: "La Paz", to: "Loreto"), .init(from: "Loreto", to: "Mulegé")], sizeName: "He"))
        .padding()
        .frame(width: 640)
}
