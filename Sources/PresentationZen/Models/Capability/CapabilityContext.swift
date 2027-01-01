//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityContext.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// What a capability may need besides its dataset and options.
public struct CapabilityContext: Sendable {
    /// The dataset's name.
    public let datasetName: String
    /// Other datasets the request names, by option.
    public let others: [String: any CapabilityDataset]
    /// Told the share done, from 0 to 1.
    private let progress: @Sendable (Double) -> Void
    /// Given what there is to show before the end.
    private let updates: @Sendable (CapabilityUpdate) -> Void
    /// Asks a permutation test to finish with what it has drawn, if anything can.
    private let stop: StopSignal?

    /// How often a test's permuted values are handed over.
    private static let interval = Duration.milliseconds(100)

    /// Creates a context.
    ///
    /// - Parameters:
    ///   - datasetName: The dataset's name.
    ///   - others: Other datasets the request names, by option (default none).
    ///   - stop: Asks a permutation test to finish with the permutations it has drawn (default never).
    ///   - progress: Told the share done, from 0 to 1 (default ignored).
    ///   - updates: Given what there is to show before the end (default ignored).
    public init(datasetName: String, others: [String: any CapabilityDataset] = [:], stop: StopSignal? = nil,
                progress: @escaping @Sendable (Double) -> Void = { _ in },
                updates: @escaping @Sendable (CapabilityUpdate) -> Void = { _ in }) {
        self.datasetName = datasetName
        self.others = others
        self.stop = stop
        self.progress = progress
        self.updates = updates
    }

    /// Shows estimates while they are tested.
    ///
    /// - Parameters:
    ///   - result: The estimates.
    ///   - test: The test that is starting.
    public func show(_ result: ResultDocument, testing test: PermutationNull) {
        updates(.estimated(result, test: test))
    }

    /// What to call after each permutation of a test whose estimates were shown. It reports progress and hands over
    /// the values a few times a second.
    ///
    /// - Parameter total: The permutations in all.
    /// - Returns: A function of the number done and the permuted statistic. It gives `false` once the request is
    ///   cancelled, or asked to finish with the permutations it has.
    public func observer(of total: Int) -> (_ done: Int, _ value: Double) -> Bool {
        let clock = ContinuousClock()
        var batch: [Double] = [], last: ContinuousClock.Instant?
        return { done, value in
            batch.append(value)
            let goesOn = !Task.isCancelled && stop?.isStopped != true
            if done == total || !goesOn || last.map({ clock.now - $0 >= Self.interval }) ?? true {
                updates(.permuted(batch))
                progress(total > 0 ? Double(done) / Double(total) : 0)
                batch.removeAll(keepingCapacity: true)
                last = clock.now
            }
            return goesOn
        }
    }

    /// Reports progress, and says whether to go on.
    ///
    /// - Parameters:
    ///   - done: The steps done.
    ///   - total: The steps in all.
    /// - Returns: `false` once the request is cancelled.
    public func shouldContinue(_ done: Int, of total: Int) -> Bool {
        progress(total > 0 ? Double(done) / Double(total) : 0)
        return !Task.isCancelled
    }
}
