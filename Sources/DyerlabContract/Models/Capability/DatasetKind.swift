//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetKind.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A kind of dataset, such as ``graph``. Open, so a module can add its own with a `static let`.
public struct DatasetKind: RawRepresentable, Hashable, Codable, Sendable {
    /// The kind's name, lower case and singular or plural as it reads in "needs …".
    public let rawValue: String

    /// Creates a kind.
    ///
    /// - Parameter rawValue: Its name.
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Nodes joined by weighted edges, such as a population graph.
    public static let graph = DatasetKind(rawValue: "graph")
    /// Named columns of numbers and text, such as a distance matrix or a spreadsheet.
    public static let table = DatasetKind(rawValue: "table")
}
