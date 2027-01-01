//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PointInspector.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftUI

/// A layer over a chart of points that names the one under the pointer, or the one tapped, and gives its values.
///
/// The selection is kept here rather than by the chart, so moving the pointer doesn't draw thousands of points again.
struct PointInspector: View {
    /// How far from a point the pointer can be, in points.
    private static let reach: CGFloat = 16

    /// The points. Those without a label aren't named.
    let rows: [PlotRow]
    /// What the horizontal values are.
    let xLabel: String
    /// What the vertical values are.
    let yLabel: String
    /// The chart, for where its points are.
    let proxy: ChartProxy

    /// The point under the pointer.
    @State private var selected: Selection?

    /// A point and where it is drawn.
    private struct Selection: Equatable {
        /// The point.
        let row: PlotRow
        /// Where it is drawn.
        let position: CGPoint
    }

    /// An invisible layer that follows the pointer, and the name of the point under it.
    var body: some View {
        GeometryReader { geometry in
            Rectangle()
                .fill(.clear)
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    if case .active(let location) = phase {
                        selected = nearest(to: location, in: geometry)
                    } else {
                        selected = nil
                    }
                }
                .gesture(SpatialTapGesture().onEnded { selected = nearest(to: $0.location, in: geometry) })
            if let selected {
                // The guides run outside the main actor, so they take the size and not the geometry.
                let size = geometry.size
                Circle()
                    .stroke(.primary, lineWidth: 1.5)
                    .frame(width: 11, height: 11)
                    .position(selected.position)
                    .allowsHitTesting(false)
                tooltip(selected.row)
                    .fixedSize()
                    // Beside the point, on the side with more room.
                    .alignmentGuide(.leading) { tooltip in
                        let isRight = selected.position.x > size.width / 2
                        return isRight ? tooltip.width - selected.position.x + 12 : -selected.position.x - 12
                    }
                    .alignmentGuide(.top) { tooltip in
                        let isLow = selected.position.y > size.height / 2
                        return isLow ? tooltip.height - selected.position.y : -selected.position.y
                    }
                    .frame(width: size.width, height: size.height, alignment: .topLeading)
                    .allowsHitTesting(false)
            }
        }
    }

    /// The point's name and values.
    private func tooltip(_ row: PlotRow) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.label ?? "").font(.caption.bold())
            Text("\(xLabel): \(Self.text(row.xDouble))").font(.caption2)
            Text("\(yLabel): \(Self.text(row.y))").font(.caption2)
        }
        .padding(6)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
    }

    /// A value for reading: whole numbers, such as positions, in full.
    ///
    /// - Parameter value: The value.
    /// - Returns: The value as text.
    static func text(_ value: Double) -> String {
        value == value.rounded() ? value.formatted() : value.formatted(.number.precision(.significantDigits(4)))
    }

    /// The named point nearest a place, if one is within reach.
    private func nearest(to location: CGPoint, in geometry: GeometryProxy) -> Selection? {
        guard let frame = proxy.plotFrame else { return nil }
        let origin = geometry[frame].origin
        var best: (selection: Selection, distance: CGFloat)?
        for row in rows where row.label?.isEmpty == false {
            guard let place = proxy.position(for: (x: row.xDouble, y: row.y)) else { continue }
            let position = CGPoint(x: place.x + origin.x, y: place.y + origin.y)
            let distance = hypot(position.x - location.x, position.y - location.y)
            if distance < (best?.distance ?? Self.reach) { best = (Selection(row: row, position: position), distance) }
        }
        return best?.selection
    }
}

// MARK: - Previews

#Preview {
    let rows = DataTable.sampleScatter.label("label").plotRows
    Chart(rows) {
        PointMark(x: .value("X Value", $0.xDouble), y: .value("Y Value", $0.y))
    }
    .chartOverlay {
        PointInspector(rows: rows, xLabel: "Observed heterozygosity", yLabel: "Inbreeding coefficient", proxy: $0)
    }
    .padding()
    .frame(width: 600, height: 400)
}
