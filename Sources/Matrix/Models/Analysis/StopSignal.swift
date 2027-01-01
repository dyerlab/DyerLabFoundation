//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StopSignal.swift
//  Matrix
//
//  How whoever is watching a permutation test asks it to finish with the
//  permutations it has, rather than to throw them away.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Synchronization

/// A flag a running test checks to know it was asked to stop and finish with what it has drawn.
///
/// Cancelling the task instead throws the work away.
public final class StopSignal: Sendable {
    /// Whether the signal was given.
    private let flag = Atomic<Bool>(false)

    /// Creates a signal that hasn't been given.
    public init() {}

    /// Asks the test to stop after the permutation it is drawing.
    public func stop() { flag.store(true, ordering: .relaxed) }

    /// Whether the test has been asked to stop.
    public var isStopped: Bool { flag.load(ordering: .relaxed) }
}
