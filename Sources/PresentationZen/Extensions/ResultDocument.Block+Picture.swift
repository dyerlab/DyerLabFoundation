//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument.Block+Picture.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftUI

public extension ResultDocument.Block {

    /// Draws the block, if it is a figure.
    ///
    /// - Parameter format: The picture's size and resolution (default a publication figure's).
    /// - Returns: A PNG, or `nil` for text, a table, or a figure that can't be drawn.
    @MainActor
    func pngData(_ format: PlotImageFormat = .figure) -> Data? {
        switch self {
        case .plot(let plot): DataPlot(plot)?.pngData(format)
        case .map(let map):
            VStack(alignment: .leading) {
                PlainMap(map: map)
                MapSizeLegend(name: map.sizeName, scale: map.scale)
            }
            .pngData(format)
        case .network(let network): ResultNetworkView(network, isPicture: true).padding(8).pngData(format)
        case .grid(let grid): ResultGridView(grid, isPicture: true).padding(8).pngData(format)
        case .permutations(let null): NullDistributionView(null).padding().pngData(format)
        case .text, .table: nil
        }
    }
}
