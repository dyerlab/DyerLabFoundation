//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MapSizeLegend.swift
//  PresentationZen
//
//  What the sizes of a map's circles mean.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// The smallest and largest circles of a map with their numbers; nothing if the circles are all alike.
struct MapSizeLegend: View {
    /// The map.
    let map: ResultMap

    var body: some View {
        if let name = map.sizeName, let range = map.sizeRange {
            HStack {
                Text(name)
                ForEach(range.lowerBound < range.upperBound ? [range.lowerBound, range.upperBound] : [range.lowerBound],
                        id: \.self) { size in
                    Circle()
                        .fill(.blue.opacity(0.6))
                        .frame(width: map.diameter(for: size), height: map.diameter(for: size))
                    Text(size, format: .number.precision(.significantDigits(1...4)))
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Previews

#Preview {
    MapSizeLegend(map: ResultMap([.init("A", latitude: 0, longitude: 0, size: 0.41),
                                  .init("B", latitude: 1, longitude: 1, size: 0.72)], sizeName: "He"))
        .padding()
}
