//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Capability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Something that can be done to a dataset, described well enough that a menu, a language model and the documentation
/// need nothing else.
///
/// Conform an `enum` with no cases. Everything a caller must know goes in ``description``; by the time
/// ``perform(_:_:context:)`` runs, the options have been checked against it.
public protocol Capability: Sendable {
    /// The type of dataset it works on.
    associatedtype Input: CapabilityDataset

    /// What it is, what it needs and its options.
    static var description: CapabilityDescription { get }

    /// Carries out a request.
    ///
    /// - Parameters:
    ///   - input: The dataset.
    ///   - arguments: The options, already checked.
    ///   - context: The dataset's name, other datasets, and progress.
    /// - Returns: The result, and a new dataset if it makes one.
    /// - Throws: A ``RequestProblem`` for what only trying can reveal.
    static func perform(_ input: Input, _ arguments: CapabilityArguments, context: CapabilityContext) throws
        -> CapabilityOutput
}
