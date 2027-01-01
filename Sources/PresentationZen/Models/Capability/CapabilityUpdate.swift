//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityUpdate.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What a capability has to show before it finishes.
public enum CapabilityUpdate: Sendable {
    /// The estimates, whose permutation test is starting. From here on a `StopSignal` finishes the test early.
    case estimated(ResultDocument, test: PermutationNull)
    /// More permuted statistics, in the order drawn.
    case permuted([Double])
}
