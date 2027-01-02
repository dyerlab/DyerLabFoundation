//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Images.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftUI

public extension ResultDocument {

    /// Draws the result's figures.
    ///
    /// - Parameter format: The pictures' size and resolution.
    /// - Returns: One PNG per figure, in order; a figure that can't be drawn is left out.
    @MainActor
    func images(_ format: PlotImageFormat = PlotImageFormat(size: CGSize(width: 640, height: 426), scale: 2))
        -> [Data] {
        blocks.compactMap { $0.pngData(format) }
    }
}
