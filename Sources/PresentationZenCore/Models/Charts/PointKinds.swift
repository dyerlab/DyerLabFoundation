//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PointKinds.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// The kinds of points in a plot, each with a color. The first is the ordinary one, and is drawn below the others.
struct PointKinds {
    /// The colors of the kinds, in order, used again from the start if there are more kinds.
    private static let colors: [Color] = [.blue, .orange, .green, .purple, .pink, .teal]

    /// The points of each kind.
    let groups: [(name: String, color: Color, rows: [PlotRow])]

    /// Sorts points by their series, in the order the series first appear.
    ///
    /// - Parameter rows: The points.
    init(_ rows: [PlotRow]) {
        var names: [String] = [], members: [String: [PlotRow]] = [:]
        for row in rows {
            let name = row.series ?? ""
            if members[name] == nil { names.append(name) }
            members[name, default: []].append(row)
        }
        groups = names.enumerated().map { ($1, Self.colors[$0 % Self.colors.count], members[$1] ?? []) }
    }

    /// The kinds' names beside their colors, if there is more than one.
    @ViewBuilder var legend: some View {
        if groups.count > 1 {
            HStack(spacing: 14) {
                ForEach(groups, id: \.name) { group in
                    Label {
                        Text("\(group.name) (\(group.rows.count.formatted()))")
                    } icon: {
                        Circle().fill(group.color).frame(width: 8, height: 8)
                    }
                    .labelStyle(.titleAndIcon)
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
    }
}
