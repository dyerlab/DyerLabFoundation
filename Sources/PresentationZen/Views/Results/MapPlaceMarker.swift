//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MapPlaceMarker.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A place's circle on Apple's map, pale if its value isn't known.
struct MapPlaceMarker: View {
    /// The map, which says what the sizes mean.
    let map: ResultMap
    /// The place.
    let place: ResultMap.Place

    /// The circle, with the place's name and value under the pointer.
    var body: some View {
        let isMissing = map.sizeName != nil && place.size == nil
        Circle()
            .fill(.tint.opacity(isMissing ? 0.15 : 0.75))
            .stroke(isMissing ? AnyShapeStyle(.tint) : AnyShapeStyle(.white), lineWidth: 1.5)
            .frame(width: map.diameter(for: place.size), height: map.diameter(for: place.size))
            .help(map.sizeName.map { "\(place.name): \($0) \(place.size.map(ResultTable.text) ?? "missing")" }
                  ?? place.name)
    }
}

// MARK: - Previews

#Preview {
    let place = ResultMap.Place("La Paz", latitude: 24.1, longitude: -110.3, size: 0.41)
    MapPlaceMarker(map: ResultMap([place], sizeName: "He"), place: place)
        .padding()
}
