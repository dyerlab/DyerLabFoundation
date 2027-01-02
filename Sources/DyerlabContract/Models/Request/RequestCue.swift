//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestCue.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Words that ask for a capability.
///
/// ```swift
/// RequestCue(#"\bhwe\b|\bhardy"#)
/// RequestCue(#"\bsummar"#, strength: .vague, yieldsTo: ["locus_summary"])
/// ```
public struct RequestCue: Hashable, Sendable {

    /// How surely a cue means its capability. Only the surest found in a request count.
    public enum Strength: Int, Comparable, Sendable {
        /// Words such as "show", tried when nothing else is found for any kind of dataset.
        case last
        /// Words that could mean something else in a longer request.
        case faint
        /// Words for a description of the data, such as "summarize".
        case vague
        /// Words for a question rather than an analysis, such as "differ".
        case general
        /// The analysis, by one of its names.
        case named
        /// Words that leave no room for another analysis, whatever else they seem to name.
        case only

        /// Whether one is less sure than another.
        ///
        /// - Parameters:
        ///   - lhs: The first.
        ///   - rhs: The second.
        /// - Returns: Whether the first is less sure.
        public static func < (lhs: Strength, rhs: Strength) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    /// Regular expressions that must all match.
    public var patterns: [String]
    /// A regular expression that must not match, if there is one.
    public var unless: String?
    /// How surely it means the capability.
    public var strength: Strength
    /// Whether it stands beside whatever else is named rather than competing with it, as a map does.
    public var isAlongside: Bool
    /// Whether the words must give a range of the dataset's names, such as "Pop1 to Pop9".
    public var needsNameRange: Bool
    /// The ids of capabilities that are meant instead when they are also named.
    public var yieldsTo: Set<String>
    /// The language of the words.
    public var language: String

    /// Creates a cue.
    ///
    /// - Parameters:
    ///   - patterns: Regular expressions that must all match.
    ///   - strength: How surely it means the capability (default `named`).
    ///   - unless: A regular expression that must not match (default `nil`, none).
    ///   - isAlongside: Whether it stands beside whatever else is named (default `false`).
    ///   - needsNameRange: Whether the words must give a range of the dataset's names (default `false`).
    ///   - yieldsTo: The ids of capabilities that are meant instead when they are also named (default none).
    ///   - language: The language of the words (default `"en"`).
    public init(_ patterns: String..., strength: Strength = .named, unless: String? = nil, isAlongside: Bool = false,
                needsNameRange: Bool = false, yieldsTo: Set<String> = [], language: String = "en") {
        self.patterns = patterns
        self.strength = strength
        self.unless = unless
        self.isAlongside = isAlongside
        self.needsNameRange = needsNameRange
        self.yieldsTo = yieldsTo
        self.language = language
    }

    /// Whether some words have the cue.
    ///
    /// - Parameter words: The words.
    /// - Returns: `true` if every pattern matches and nothing rules it out.
    public func matches(_ words: RequestWords) -> Bool {
        patterns.allSatisfy(words.contains) && unless.map(words.contains) != true
            && (!needsNameRange || words.hasNameRange)
    }
}
