//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityDataset.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// Data that capabilities can work on.
///
/// Conform a data type to make it available to every capability written for its kind.
public protocol CapabilityDataset: Sendable {
    /// The kind of dataset this type holds.
    static var kind: DatasetKind { get }

    /// What a caller can know about it without seeing its contents.
    var profile: DatasetProfile { get }
}
