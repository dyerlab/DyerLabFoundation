//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PublishOutcome.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// What became of a connection's changes.
public enum PublishOutcome: Equatable, Sendable {
    /// There were none.
    case unchanged
    /// The library file has them.
    case published
    /// Something else changed the library file meanwhile, so it was left alone and the changes are in a new file.
    case keptBoth(URL)
}
