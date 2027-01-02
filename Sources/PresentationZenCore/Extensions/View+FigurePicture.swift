//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  View+FigurePicture.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

public extension View {

    /// Lets a figure be copied as a picture from its shortcut menu, and dragged into another app or the Finder.
    ///
    /// The file it is dragged out as is named by the `figureTitle` in the environment.
    ///
    /// - Parameter draw: Draws the figure as a PNG, or returns `nil` if it can't be drawn. It is called when the
    ///   picture is wanted.
    /// - Returns: The figure, with the menu.
    func figurePicture(_ draw: @escaping @MainActor () -> Data?) -> some View {
        modifier(FigurePictureModifier(draw: draw, drawNow: draw))
    }

    /// Lets a figure be copied as a picture from its shortcut menu, where the picture takes time to make or dragging
    /// already does something else.
    ///
    /// - Parameter draw: Draws the figure as a PNG, or returns `nil` if it can't be drawn.
    /// - Returns: The figure, with the menu.
    func copyableFigurePicture(_ draw: @escaping @MainActor () async -> Data?) -> some View {
        modifier(FigurePictureModifier(draw: draw, drawNow: nil))
    }
}
