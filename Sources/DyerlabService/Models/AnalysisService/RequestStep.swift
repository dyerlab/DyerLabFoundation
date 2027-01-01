//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestStep.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// A choice of part of a dataset for one request, such as the populations above a latitude.
public struct RequestStep: Hashable, Sendable {
    /// The id of a capability that makes a dataset of the kind it takes, such as `filter_populations`.
    public var capability: String
    /// Its options, by name.
    public var options: [String: JSONValue]

    /// Creates a step.
    ///
    /// - Parameters:
    ///   - capability: The capability's id.
    ///   - options: Its options, by name.
    public init(_ capability: String, options: [String: JSONValue]) {
        self.capability = capability
        self.options = options
    }
}
