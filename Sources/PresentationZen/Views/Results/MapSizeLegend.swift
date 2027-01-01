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
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// The smallest and largest circles of a map or network with their numbers; nothing if the circles are all alike.
struct MapSizeLegend: View {
    /// What the sizes show, or `nil` if they are all alike.
    let name: String?
    /// How big the circles are.
    let scale: CircleScale

    /// The circles that show what the sizes mean.
    var body: some View {
        if let name, let range = scale.range {
            HStack {
                Text(name)
                ForEach(range.lowerBound < range.upperBound ? [range.lowerBound, range.upperBound] : [range.lowerBound],
                        id: \.self) { size in
                    Circle()
                        .fill(.blue.opacity(0.6))
                        .frame(width: scale.diameter(for: size), height: scale.diameter(for: size))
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
    MapSizeLegend(name: "He", scale: CircleScale([0.2, 0.6]))
        .padding()
}
