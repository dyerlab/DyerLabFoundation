//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Resampling+Concurrent.swift
//  Matrix
//
//  Permutations on every core. The labels are shuffled one after another from
//  one generator, so the permutations are those of the serial test and don't
//  depend on the number of cores; only the statistics are computed at once.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Dispatch
import Foundation
import Synchronization

extension Resampling {

    /// How long a batch of permutations should take, in seconds: short enough to stop or show progress promptly.
    private static let batchSeconds = 0.1

    /// Draws permutations of some labels and computes a statistic of each, using every core.
    ///
    /// The permutations are those of ``permutationTest(labels:iterations:seed:tag:statistic:)`` with the same seed, and
    /// are handed over in the order drawn.
    ///
    /// - Parameters:
    ///   - labels: The observed labeling, unshuffled.
    ///   - iterations: Number of permutations.
    ///   - seed: PRNG seed, for reproducibility.
    ///   - observing: Called on the caller's thread for each permutation, in order, with the number done and its
    ///     statistic; return `false` to stop. Any drawn beyond that one are thrown away.
    ///   - statistic: Computes the statistic for a labeling. It is called from several threads.
    public static func concurrentPermutations<Label: Sendable, Value: Sendable>(
        labels: [Label],
        iterations: Int,
        seed: UInt64,
        observing: (_ done: Int, _ value: Value) -> Bool,
        statistic: @Sendable ([Label]) -> Value
    ) {
        var rng = SplitMix64(seed: seed)
        var shuffled = labels
        concurrentStatistics(iterations: iterations, drawing: {
            shuffled.shuffle(using: &rng)
            return shuffled
        }, observing: observing, statistic: statistic)
    }

    /// Computes a statistic of each of many random draws, using every core.
    ///
    /// The draws are made one after another on the caller's thread, so they don't depend on the number of cores.
    ///
    /// - Parameters:
    ///   - iterations: Number of draws.
    ///   - drawing: Makes the next draw.
    ///   - observing: Called on the caller's thread for each draw, in order, with the number done and its statistic;
    ///     return `false` to stop. Any drawn beyond that one are thrown away.
    ///   - statistic: Computes the statistic of a draw. It is called from several threads.
    public static func concurrentStatistics<Draw: Sendable, Value: Sendable>(
        iterations: Int,
        drawing: () -> Draw,
        observing: (_ done: Int, _ value: Value) -> Bool,
        statistic: @Sendable (Draw) -> Value
    ) {
        let cores = max(1, ProcessInfo.processInfo.activeProcessorCount)
        let clock = ContinuousClock()
        var done = 0, size = cores
        while done < iterations {
            let start = clock.now
            let batch = (0..<min(size, iterations - done)).map { _ in drawing() }
            let results = Mutex([Value?](repeating: nil, count: batch.count))
            DispatchQueue.concurrentPerform(iterations: batch.count) { index in
                let value = statistic(batch[index])
                results.withLock { $0[index] = value }
            }
            for value in results.withLock({ $0 }).compactMap({ $0 }) {
                done += 1
                guard observing(done, value) else { return }
            }
            let taken = (clock.now - start) / .seconds(1)
            // Grown gently, as the first batch may be slower than the rest.
            size = min(max(cores, Int(Double(size) * min(4, batchSeconds / max(taken, 1e-6)))), 64 * cores)
        }
    }
}
