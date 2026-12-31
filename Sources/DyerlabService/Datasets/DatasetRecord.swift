//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetRecord.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// An open dataset.
public struct DatasetRecord: Sendable, Identifiable {
    /// Its id, such as `d1`, which requests name it by.
    public let id: String
    /// Its name.
    public let name: String
    /// What it has, and the names a request can use.
    public let profile: DatasetProfile
    /// Its data.
    public let content: any CapabilityDataset
    /// The request that made it, or `nil` if it was opened or added.
    public let provenance: Provenance?

    /// What a caller is told about it.
    public var json: JSONValue {
        var object: [String: JSONValue] = [
            "id": .string(id), "name": .string(name), "kind": .string(profile.kind.rawValue),
            "counts": .object(Dictionary(uniqueKeysWithValues: profile.counts.map {
                ($0.key.rawValue, JSONValue.integer($0.value))
            })),
        ]
        if let provenance {
            object["made_from"] = .string(provenance.dataset)
            object["made_by"] = .string(provenance.capability)
        }
        return .object(object)
    }
}
