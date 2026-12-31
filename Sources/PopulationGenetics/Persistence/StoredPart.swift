//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StoredPart.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// A named set of columns of a stored dataset, such as a graph's `nodes`.
public struct StoredPart: Equatable, Sendable {
    /// The part's name.
    public var name: String
    /// Its columns, all the same length.
    public var columns: [FigureColumn]

    /// Creates a part.
    ///
    /// - Parameters:
    ///   - name: Its name.
    ///   - columns: Its columns.
    public init(name: String, columns: [FigureColumn]) {
        self.name = name
        self.columns = columns
    }
}
