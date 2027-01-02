//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Capability+Defaults.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What a capability says when it declares nothing, so that one can be written and run before its words are.
public extension Capability {

    /// No words ask for it.
    static var cues: [RequestCue] { [] }
    /// No numbers besides those in ``RequestTerms/numbers``.
    static var numberPatterns: [String: [String]] { [:] }
    /// Plotted only in its own way.
    static var plotSupport: PlotSupport { [] }
    /// Only the one in its description.
    static var examples: [RequestExample] { [RequestExample(description.example)] }
    /// Nothing easily mistaken for it.
    static var counterexamples: [String] { [] }
    /// Nothing beyond its description.
    static var guidance: String { "" }
    /// No statistics of its own.
    static var explains: [HelpTopic] { [] }

    /// Reads no options besides numbers, names and datasets.
    ///
    /// - Parameter words: The words.
    /// - Returns: No options.
    static func options(from words: RequestWords) -> [String: JSONValue] { [:] }

    /// Finds nothing wrong.
    ///
    /// - Parameters:
    ///   - options: The options read.
    ///   - words: The words.
    /// - Returns: `nil`.
    static func problem(with options: [String: JSONValue], in words: RequestWords) -> String? { nil }
}
