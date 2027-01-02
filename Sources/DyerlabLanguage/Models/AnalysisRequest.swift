//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisRequest.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

/// A request for the analysis service: a capability and the options the user gave.
///
/// The service checks it, fills in the defaults and reports them, so only what the user said is here.
public struct AnalysisRequest: Hashable, Sendable {
    /// The capability's id in the service's catalog.
    public var capability: String
    /// The options given, by name.
    public var options: [String: JSONValue]
    /// The part of the dataset it is about, as requests that choose populations or loci; empty for all of it.
    public var steps: [AnalysisRequest]

    /// Creates a request.
    ///
    /// - Parameters:
    ///   - capability: The capability's id in the service's catalog.
    ///   - options: The options given, by name (default none).
    ///   - steps: The part of the dataset it is about, as requests that choose populations or loci (default all of it).
    public init(capability: String, options: [String: JSONValue] = [:], steps: [AnalysisRequest] = []) {
        self.capability = capability
        self.options = options
        self.steps = steps
    }
}
