//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityArguments.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A capability's options once checked, with the defaults filled in.
public struct CapabilityArguments: Codable, Hashable, Sendable {
    /// The options, by name. One that was left out and has no default is absent.
    public var values: [String: ParameterValue]
    /// The names of the options the caller gave.
    public var given: Set<String>

    /// Creates a set of options.
    ///
    /// - Parameters:
    ///   - values: The options, by name (default none).
    ///   - given: The names of the options the caller gave (default none).
    public init(values: [String: ParameterValue] = [:], given: Set<String> = []) {
        self.values = values
        self.given = given
    }

    /// One name or choice.
    ///
    /// - Parameter name: The option.
    /// - Returns: Its value, or `nil` if it was left out.
    public func text(_ name: String) -> String? {
        if case .text(let value) = values[name] { value } else { nil }
    }

    /// Several names or choices.
    ///
    /// - Parameter name: The option.
    /// - Returns: Its values, or `nil` if it was left out.
    public func list(_ name: String) -> [String]? {
        if case .list(let values) = values[name] { values } else { nil }
    }

    /// A whole number.
    ///
    /// - Parameter name: An option with a default, or one that is required.
    /// - Returns: Its value, or 0 if there is none.
    public func integer(_ name: String) -> Int {
        if case .integer(let value) = values[name] { value } else { 0 }
    }

    /// A number.
    ///
    /// - Parameter name: The option.
    /// - Returns: Its value, or `nil` if it was left out.
    public func number(_ name: String) -> Double? {
        if case .number(let value) = values[name] { value } else { nil }
    }

    /// Yes or no.
    ///
    /// - Parameter name: The option.
    /// - Returns: Its value; `false` if it was left out.
    public func flag(_ name: String) -> Bool { values[name] == .flag(true) }

    /// The seed of the random numbers, from ``ParameterDescription/seed``.
    public var seed: UInt64 { UInt64(integer("seed")) }
}
