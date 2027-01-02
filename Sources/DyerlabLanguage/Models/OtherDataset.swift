//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OtherDataset.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

/// A dataset a request can compare the current one with. It need not be connected.
public struct OtherDataset: Hashable, Sendable {
    /// What a request calls it: its id in the same file, or its file's name, a slash and its id there.
    public var id: String
    /// Its name.
    public var name: String
    /// The kind of data.
    public var kind: DatasetKind
    /// Whether it is in the same file.
    public var isNearby: Bool

    /// Creates a dataset to compare with.
    ///
    /// - Parameters:
    ///   - id: What a request calls it: its id in the same file, or its file's name, a slash and its id there.
    ///   - name: Its name.
    ///   - kind: The kind of data.
    ///   - isNearby: Whether it is in the same file.
    public init(id: String, name: String, kind: DatasetKind, isNearby: Bool) {
        self.id = id
        self.name = name
        self.kind = kind
        self.isNearby = isNearby
    }
}
