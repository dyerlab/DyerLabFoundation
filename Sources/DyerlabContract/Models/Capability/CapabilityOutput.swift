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
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What a capability gives back.
public struct CapabilityOutput: Sendable {
    /// The result to show.
    public var result: ResultDocument
    /// A dataset it made, if any.
    public var dataset: DerivedDataset?
    /// The values used for options that were left out and whose defaults depend on the others, by name. The request
    /// line shows them in place of the default's description.
    public var used: [String: ParameterValue]
    /// Options that ended up different from what was asked for, by name, such as the permutations of a test that was
    /// stopped. They replace what was asked for.
    public var changed: [String: ParameterValue] = [:]

    /// Creates an output.
    ///
    /// - Parameters:
    ///   - result: The result to show.
    ///   - dataset: A dataset it made (default `nil`, none).
    ///   - used: The values used where a default depends on the other options (default none).
    public init(_ result: ResultDocument, dataset: DerivedDataset? = nil, used: [String: ParameterValue] = [:]) {
        self.result = result
        self.dataset = dataset
        self.used = used
    }
}
