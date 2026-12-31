//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityOutput.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// What a capability gives back.
public struct CapabilityOutput: Sendable {
    /// The result to show.
    public var result: ResultDocument
    /// A dataset it made, if any.
    public var dataset: DerivedDataset?

    /// Creates an output.
    ///
    /// - Parameters:
    ///   - result: The result to show.
    ///   - dataset: A dataset it made (default `nil`, none).
    public init(_ result: ResultDocument, dataset: DerivedDataset? = nil) {
        self.result = result
        self.dataset = dataset
    }
}
