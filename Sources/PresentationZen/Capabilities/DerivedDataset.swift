//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DerivedDataset.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A dataset a capability made from another, which is left unchanged.
public struct DerivedDataset: Sendable {
    /// Its name.
    public var name: String
    /// Its data.
    public var content: any CapabilityDataset

    /// Creates a derived dataset.
    ///
    /// - Parameters:
    ///   - name: Its name.
    ///   - content: Its data.
    public init(name: String, content: any CapabilityDataset) {
        self.name = name
        self.content = content
    }
}
