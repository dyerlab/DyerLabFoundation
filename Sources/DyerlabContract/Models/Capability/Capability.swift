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
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Something that can be done to a dataset, described well enough that a menu, a language model and the documentation
/// need nothing else.
///
/// Conform an `enum` with no cases. Everything a caller must know goes in ``description``; by the time
/// ``perform(_:_:context:)`` runs, the options have been checked against it.
///
/// The words that ask for it, how they give its options, examples and help have defaults. Declare them in an extension
/// beside it: ``cues`` and ``examples`` at least, as without them nobody can ask for it in words.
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

    // MARK: - Asking for it

    /// The words that ask for it. Any one is enough.
    static var cues: [RequestCue] { get }

    /// The ways its numbers are written, by option, besides ``RequestTerms/numbers``. In each pattern the last group is
    /// the number. A number whose words end in `%` or "percent" is divided by 100.
    static var numberPatterns: [String: [String]] { get }

    /// The common ways of plotting it supports.
    static var plotSupport: PlotSupport { get }

    /// Reads the options that words choose. Numbers, and names of the dataset's, are read without it.
    ///
    /// - Parameter words: The words, with the dataset's names found in them.
    /// - Returns: Only the options the words give. Several values for an option that takes one are refused.
    static func options(from words: RequestWords) -> [String: JSONValue]

    /// Why it can't do what the words ask, so that no part of a request is ignored.
    ///
    /// - Parameters:
    ///   - options: The options read.
    ///   - words: The words.
    /// - Returns: What to tell the person, or `nil` if nothing is wrong.
    static func problem(with options: [String: JSONValue], in words: RequestWords) -> String?

    // MARK: - Explaining it

    /// Requests it answers, the one in its ``description`` first.
    static var examples: [RequestExample] { get }

    /// Requests easily mistaken for one it answers.
    static var counterexamples: [String] { get }

    /// When to use it and what it assumes, in Markdown with a level-two heading for each passage.
    static var guidance: String { get }

    /// The topics on its statistics.
    static var explains: [HelpTopic] { get }
}
