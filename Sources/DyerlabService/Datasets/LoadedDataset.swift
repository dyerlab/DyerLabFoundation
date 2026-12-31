//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LoadedDataset.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// A dataset read from a file, not yet open.
public struct LoadedDataset: Sendable {
    /// Its name.
    public var name: String
    /// Its data.
    public var content: any CapabilityDataset
    /// How the file was read, where that wasn't obvious.
    public var notes: [String]

    /// Creates a loaded dataset.
    ///
    /// - Parameters:
    ///   - name: Its name.
    ///   - content: Its data.
    ///   - notes: How the file was read (default nothing).
    public init(name: String, content: any CapabilityDataset, notes: [String] = []) {
        self.name = name
        self.content = content
        self.notes = notes
    }
}
