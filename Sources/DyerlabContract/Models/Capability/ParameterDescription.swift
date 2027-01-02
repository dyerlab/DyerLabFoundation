//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterDescription.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// One option of a capability: what it is, what it can be and what happens without it.
public struct ParameterDescription: Codable, Hashable, Sendable {

    /// What an option can be.
    public enum Values: Codable, Hashable, Sendable {
        /// One of a fixed set.
        case choice([ParameterChoice])
        /// A whole number in a range.
        case integer(ClosedRange<Int>)
        /// A number in a range.
        case number(ClosedRange<Double>)
        /// Yes or no.
        case flag
        /// A name from the dataset, such as one of its populations.
        case names(DatasetFact)
        /// One of a fixed set, or a name from the dataset, such as a fact its populations were decorated with.
        case choiceOrName([ParameterChoice], DatasetFact)
        /// Another open dataset of a kind.
        case dataset(DatasetKind)
    }

    /// What happens when an option isn't given.
    public enum Omission: Codable, Hashable, Sendable {
        /// The request is refused.
        case required
        /// This value is used.
        case uses(ParameterValue)
        /// Nothing is passed on, which means this, such as "all loci".
        case means(String)
        /// Only some requests need it, and those use this. The others leave it off the request line.
        case usesIfNeeded(String)
    }

    /// The option's name, in lower case with underscores.
    public var name: String
    /// What the option is, in a sentence or two.
    public var summary: String
    /// What it can be.
    public var values: Values
    /// Whether several values can be given.
    public var allowsSeveral: Bool
    /// What happens without it.
    public var whenOmitted: Omission

    /// Creates a description.
    ///
    /// - Parameters:
    ///   - name: The option's name, in lower case with underscores.
    ///   - summary: What the option is.
    ///   - values: What it can be.
    ///   - allowsSeveral: Whether several values can be given (default `false`). Only choices and names can be.
    ///   - whenOmitted: What happens without it (default ``Omission/required``).
    public init(_ name: String, _ summary: String, _ values: Values, allowsSeveral: Bool = false,
                whenOmitted: Omission = .required) {
        self.name = name
        self.summary = summary
        self.values = values
        self.allowsSeveral = allowsSeveral
        self.whenOmitted = whenOmitted
    }
}
