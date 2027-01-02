//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FigurePictureModifier.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// Lets a figure be copied as a picture from its shortcut menu, and dragged into another app.
struct FigurePictureModifier: ViewModifier {
    /// Draws the figure as a PNG, or returns `nil` if it can't be drawn.
    let draw: @MainActor () async -> Data?
    /// Draws it without waiting, which a drag needs, or `nil` where dragging already does something else, such as
    /// moving a map.
    let drawNow: (@MainActor () -> Data?)?

    /// The figure's title.
    @Environment(\.figureTitle) private var title

    /// The figure, with its menu.
    func body(content: Content) -> some View {
        if let drawNow {
            content
                .contentShape(Rectangle())
                .onDrag { drawNow().map { FigurePicture(data: $0, title: title).itemProvider() } ?? NSItemProvider() }
                .contextMenu { copyButton }
        } else {
            content
                .contextMenu { copyButton }
        }
    }

    /// Copies the picture.
    private var copyButton: some View {
        Button("Copy Image", systemImage: "photo.on.rectangle") {
            Task {
                if let data = await draw() { DLPasteboard.system.copy(png: data) }
            }
        }
    }
}

// MARK: - Previews

#Preview {
    BarPlot(DataTable(numbers: ["v": [1, 2]], strings: ["n": ["a", "b"]], roles: [.x: "n", .y: "v"]))
        .figurePicture { Text("The picture").pngData() }
        .environment(\.figureTitle, "Two bars")
        .padding()
        .frame(width: 400, height: 300)
}
