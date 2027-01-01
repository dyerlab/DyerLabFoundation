//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetProfile.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What a caller can know about a dataset without seeing its contents: how many of each thing it has, and the names a
/// request can use.
public struct DatasetProfile: Codable, Hashable, Sendable {
    /// The kind of dataset.
    public var kind: DatasetKind
    /// How many there are of each thing.
    public var counts: [DatasetFact: Int]
    /// The names a request can use, such as the populations'.
    public var names: [DatasetFact: [String]]

    /// Creates a profile.
    ///
    /// - Parameters:
    ///   - kind: The kind of dataset.
    ///   - counts: How many there are of each thing.
    ///   - names: The names a request can use.
    public init(kind: DatasetKind, counts: [DatasetFact: Int], names: [DatasetFact: [String]] = [:]) {
        self.kind = kind
        self.counts = counts
        self.names = names
    }
}
