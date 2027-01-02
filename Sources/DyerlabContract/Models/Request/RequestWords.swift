//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestWords.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A request's words, taken out as parts of them are understood, and the dataset's own names found among them.
///
/// Patterns are regular expressions, and case is ignored. Greek letters are spelled out, so Φ_ST is `phi_ST` here.
public struct RequestWords: Sendable {

    // A private-use character no request contains.
    /// Stands in for a name already taken out of the words.
    package static let nameMark = "\u{E000}"

    /// The words not yet understood.
    package var remaining: String
    /// The dataset's names in the words, in the order they come, by what they name.
    public var names: [DatasetFact: [String]] = [:]

    /// Prepares a person's words.
    ///
    /// - Parameter prompt: What was typed.
    public init(_ prompt: String) {
        var text = prompt.precomposedStringWithCompatibilityMapping
        for (symbol, plain) in [("’", "'"), ("′", "'"), ("‘", "'"), ("Φ", "phi"), ("φ", "phi"), ("ϕ", "phi"),
                                ("θ", "theta"), ("−", "-"), ("=>", ">="), ("=<", "<=")] {
            text = text.replacingOccurrences(of: symbol, with: plain)
        }
        remaining = text
    }

    // MARK: - Matching

    /// Whether the words left match a pattern, ignoring case.
    ///
    /// - Parameter pattern: A regular expression.
    /// - Returns: `true` if any part matches.
    public func contains(_ pattern: String) -> Bool { firstMatch(pattern) != nil }

    /// The first part of the words left that matches a pattern, ignoring case.
    ///
    /// - Parameter pattern: A regular expression.
    /// - Returns: The matching text, or `nil`.
    public func firstMatch(_ pattern: String) -> String? {
        remaining.range(of: pattern, options: [.regularExpression, .caseInsensitive]).map { String(remaining[$0]) }
    }

    /// Takes the first part that matches a pattern, so nothing else uses it.
    ///
    /// - Parameters:
    ///   - pattern: A regular expression.
    ///   - isCaseSensitive: Whether case must match.
    ///   - replacement: What to leave in its place.
    /// - Returns: The match and its captured groups (empty if a group matched nothing), or `nil`.
    public mutating func take(_ pattern: String, isCaseSensitive: Bool = false,
                              leaving replacement: String = " ") -> [String]? {
        guard let expression = try? NSRegularExpression(pattern: pattern,
                                                        options: isCaseSensitive ? [] : [.caseInsensitive]),
              let match = expression.firstMatch(in: remaining, range: NSRange(remaining.startIndex..., in: remaining)),
              let whole = Range(match.range, in: remaining) else { return nil }
        let groups = (0..<match.numberOfRanges).map { index in
            Range(match.range(at: index), in: remaining).map { String(remaining[$0]) } ?? ""
        }
        remaining.replaceSubrange(whole, with: replacement)
        return groups
    }

    /// What "plot Y by X" gives for X if it is a single word, other than the loci. An analysis that made nothing of it
    /// must say so.
    public var unknownAxis: String? {
        firstMatch(#"(?<=\bplot by )(?!(?:the |all |each )*(?:loc|marker))[\w.'-]+"#)
    }

    // MARK: - Names

    /// The dataset's names of one kind in the words.
    ///
    /// - Parameter fact: What they name.
    /// - Returns: The names, in the order they come.
    public func names(_ fact: DatasetFact) -> [String] { names[fact] ?? [] }

    /// Whether two names are the ends of a range, such as "Pop01 to Pop05".
    public var hasNameRange: Bool {
        contains(Self.nameMark + #"\s*(?:to|through|thru|-|–|:|\.\.+)\s*"# + Self.nameMark)
    }

    // MARK: - Choosing

    /// The first value whose words are there.
    ///
    /// - Parameter choices: Each value with its pattern, the first to try first.
    /// - Returns: The value, or `nil` if none is named.
    public func choice(_ choices: KeyValuePairs<String, String>) -> JSONValue? {
        choices.first { contains($0.value) }.map { .string($0.key) }
    }

    /// Every value whose words are there.
    ///
    /// - Parameter choices: Each value with its pattern.
    /// - Returns: The values in the order given, or `nil` if none is named.
    public func choices(_ choices: KeyValuePairs<String, String>) -> JSONValue? {
        let found = choices.filter { contains($0.value) }.map(\.key)
        return found.isEmpty ? nil : .list(found)
    }

    /// Whether a table or a plot is asked for, if either is: `"table"` or `"plot"`.
    public var output: JSONValue? { choice(["table": RequestTerms.table, "plot": RequestTerms.plot]) }
}
