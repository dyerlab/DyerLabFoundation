//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnyCapability.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// A capability of any type, for lists of them.
public struct AnyCapability: Sendable {
    /// The capability, for the words that ask for it and its help.
    public let type: any Capability.Type
    /// What it is, what it needs and its options.
    public let description: CapabilityDescription
    /// Carries out the capability, whatever its type.
    private let run: @Sendable (any CapabilityDataset, CapabilityArguments, CapabilityContext) throws
        -> CapabilityOutput

    /// Wraps a capability.
    ///
    /// - Parameter type: The capability.
    public init<C: Capability>(_ type: C.Type) {
        let description = C.description
        self.type = type
        self.description = description
        run = { dataset, arguments, context in
            guard let input = dataset as? C.Input else {
                throw RequestProblem(description.obstacle(for: dataset.profile)
                                     ?? "\(description.title) can’t read this dataset.")
            }
            return try C.perform(input, arguments, context: context)
        }
    }

    /// Carries out a request.
    ///
    /// - Parameters:
    ///   - dataset: The dataset.
    ///   - arguments: The options, already checked.
    ///   - context: The dataset's name, other datasets, and progress.
    /// - Returns: The result, and a new dataset if it makes one.
    /// - Throws: A `RequestProblem`.
    public func perform(_ dataset: any CapabilityDataset, _ arguments: CapabilityArguments,
                        context: CapabilityContext) throws -> CapabilityOutput {
        try run(dataset, arguments, context)
    }
}
