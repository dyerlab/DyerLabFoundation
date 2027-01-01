//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StratumAttributes.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Facts about a population besides its genotypes and coordinates, such as its elevation or watershed.
public struct StratumAttributes: Hashable, Sendable {
    /// The numbers, by name.
    public var numbers: [String: Double]
    /// The text, by name.
    public var text: [String: String]

    /// Creates attributes.
    ///
    /// - Parameters:
    ///   - numbers: The numbers, by name (default none).
    ///   - text: The text, by name (default none).
    public init(numbers: [String: Double] = [:], text: [String: String] = [:]) {
        self.numbers = numbers
        self.text = text
    }
}
