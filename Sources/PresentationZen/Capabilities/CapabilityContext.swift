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
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// What a capability may need besides its dataset and options.
public struct CapabilityContext: Sendable {
    /// The dataset's name.
    public let datasetName: String
    /// Other datasets the request names, by option.
    public let others: [String: any CapabilityDataset]
    private let progress: @Sendable (Double) -> Void

    /// Creates a context.
    ///
    /// - Parameters:
    ///   - datasetName: The dataset's name.
    ///   - others: Other datasets the request names, by option (default none).
    ///   - progress: Told the share done, from 0 to 1 (default ignored).
    public init(datasetName: String, others: [String: any CapabilityDataset] = [:],
                progress: @escaping @Sendable (Double) -> Void = { _ in }) {
        self.datasetName = datasetName
        self.others = others
        self.progress = progress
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
