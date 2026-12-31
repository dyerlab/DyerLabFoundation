//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterChoice.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// One of the values an option can take, with the words people use for it.
public struct ParameterChoice: Codable, Hashable, Sendable {
    /// The value.
    public var value: String
    /// What it is.
    public var title: String
    /// Other words for it.
    public var synonyms: [String]

    /// Creates a choice.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - title: What it is.
    ///   - synonyms: Other words for it (default none).
    public init(_ value: String, _ title: String, synonyms: [String] = []) {
        self.value = value
        self.title = title
        self.synonyms = synonyms
    }
}
