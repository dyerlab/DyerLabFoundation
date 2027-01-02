//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestExample.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A request in a person's words, and the options it should be read as.
///
/// Help shows examples, suggestions are made from them, and the conformance tests check that each is read as it says.
public struct RequestExample: Hashable, Sendable {
    /// The words.
    public var words: String
    /// The options they give; those left out take their defaults.
    public var options: [String: JSONValue]
    /// Whether help shows it.
    public var isShown: Bool
    /// The language of the words.
    public var language: String

    /// Creates an example.
    ///
    /// - Parameters:
    ///   - words: The words.
    ///   - options: The options they give (default none).
    ///   - isShown: Whether help shows it (default `true`).
    ///   - language: The language of the words (default `"en"`).
    public init(_ words: String, _ options: [String: JSONValue] = [:], isShown: Bool = true, language: String = "en") {
        self.words = words
        self.options = options
        self.isShown = isShown
        self.language = language
    }
}
