//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestWords+Names.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

extension RequestWords {

    /// Names worth looking for, the longest first so that none is found inside another.
    static func longestFirst(_ names: [String]?) -> [String] {
        (names ?? []).filter { $0.contains { $0.isLetter || $0.isNumber } }.sorted { ($0.count, $1) > ($1.count, $0) }
    }

    /// A pattern for a name of the dataset's, which may be typed with other punctuation: "mean temp" is `mean_temp`.
    static func pattern(for name: String, isPlural: Bool = false) -> String {
        let parts = name.split { !$0.isLetter && !$0.isNumber }
            .map { NSRegularExpression.escapedPattern(for: String($0)) }
        let words = parts.joined(separator: #"[\s_.-]*"#) + (isPlural ? "s?" : "")
        // A short name could be a word, so its case has to match.
        return #"(?<![\w.])"# + (name.count <= 3 ? "(?-i:\(words))" : "(?:\(words))") + #"(?!\w)"#
    }

    /// Whether a name of the dataset's is still in the words.
    ///
    /// - Parameter name: The name.
    /// - Returns: `true` if it is there, in whatever punctuation.
    func mentions(_ name: String) -> Bool { contains(Self.pattern(for: name)) }

    /// Takes words that name a contig, such as "along chromosome 1" where the loci's is `1` or `chr1`, leaving
    /// "the contig" in its place.
    ///
    /// - Parameter name: The contig's name in the dataset.
    mutating func takeContig(_ name: String) {
        let prefix = #"(?:chromosome|chrom|chr|contig|scaffold|linkage group|lg)"#
        let core = name.replacingOccurrences(of: "^" + prefix + #"[\s_-]*"#, with: "",
                                             options: [.regularExpression, .caseInsensitive])
        guard !core.isEmpty else { return }
        _ = take(#"\b"# + prefix + #"[\s_-]*"# + NSRegularExpression.escapedPattern(for: core) + #"(?!\w)"#,
                 leaving: "contig")
    }

    /// Takes the grouping in words such as "by watershed".
    ///
    /// - Parameter names: The groupings to look for.
    /// - Returns: The one found, or none.
    mutating func takeGrouping(_ names: [String]) -> [String] {
        Self.longestFirst(names).first {
            take(#"\b(?:by|per|among|between|within|across|for each|in each)\s+(?:the\s+|each\s+)?"#
                 + Self.pattern(for: $0, isPlural: true)) != nil
        }.map { [$0] } ?? []
    }

    /// Takes the dataset's facts in the words, in whatever punctuation, unless they begin a condition.
    ///
    /// - Parameter names: The facts to look for.
    /// - Returns: Those found.
    mutating func takeFacts(_ names: [String]) -> [String] {
        Self.longestFirst(names).filter {
            take(#"(?<!\bwhere )(?<!\bwhose )(?<!\bwhere the )(?<!\bwith )"# + Self.pattern(for: $0)) != nil
        }
    }

    /// Takes the names in the words.
    ///
    /// - Parameter names: The names to look for.
    /// - Returns: Those found, in the order the words give them.
    mutating func takeNames(_ names: [String]) -> [String] {
        // A name that is only a number needs "population" or the like before it.
        let takesNumbers = contains(#"\b(?:pop(?:ulation)?s?|sites?|nodes?|columns?|loc(?:us|i))\s+\d"#)
        var found: [(name: String, position: Int)] = []
        // Longest first, so "Pop01 North" isn't read as "Pop01".
        for name in Set(names).sorted(by: { ($0.count, $1) > ($1.count, $0) })
        where !name.isEmpty && (takesNumbers || Double(name) == nil) {
            while let position = takeName(name) { found.append((name, position)) }
        }
        var taken: Set<String> = []
        return found.sorted { $0.position < $1.position }.map(\.name).filter { taken.insert($0).inserted }
    }

    /// Takes a name that follows some words.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - lead: A regular expression for the words before it.
    /// - Returns: Whether it was there.
    mutating func takeName(_ name: String, after lead: String) -> Bool {
        take(lead + NSRegularExpression.escapedPattern(for: name) + #"s?\b"#) != nil
    }

    /// Takes one appearance of a name, leaving marks of the same length so that positions still compare.
    ///
    /// - Returns: Where it was, or `nil` if it isn't there.
    private mutating func takeName(_ name: String) -> Int? {
        let pattern = #"(?<![\w.])"# + NSRegularExpression.escapedPattern(for: name) + #"(?![\w]|\.\d)"#
        // A short name could be a word ("He", "no"), so its case has to match.
        let options: String.CompareOptions = name.count <= 3 ? .regularExpression
            : [.regularExpression, .caseInsensitive]
        guard let range = remaining.range(of: pattern, options: options) else { return nil }
        let position = remaining.utf16.distance(from: remaining.startIndex, to: range.lowerBound)
        remaining.replaceSubrange(range, with: String(repeating: Self.nameMark, count: remaining[range].utf16.count))
        return position
    }
}
