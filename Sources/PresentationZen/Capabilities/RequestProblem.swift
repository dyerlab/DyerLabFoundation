//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestProblem.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Why a request can't be carried out, written so the person or model that made it can correct it.
public struct RequestProblem: Error, Codable, Hashable, Sendable, LocalizedError {
    /// The option at fault, if it is one option.
    public var parameter: String?
    /// What is wrong, and what is allowed.
    public var message: String

    /// A name the request gave that the dataset doesn't have, if that is what is wrong.
    ///
    /// A model must not swap in another name to get past the refusal, so whoever passes the message to one can say so.
    public var missingName: String?

    /// The message.
    public var errorDescription: String? { message }

    /// Creates a problem.
    ///
    /// - Parameters:
    ///   - parameter: The option at fault (default `nil`, none in particular).
    ///   - message: What is wrong, and what is allowed.
    ///   - missingName: The name the dataset doesn't have (default `nil`, that isn't what is wrong).
    public init(parameter: String? = nil, _ message: String, missingName: String? = nil) {
        self.parameter = parameter
        self.message = message
        self.missingName = missingName
    }
}
