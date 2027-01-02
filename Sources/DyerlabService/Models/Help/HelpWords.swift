//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpWords.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

/// Words prepared for finding a help topic: lower case, with symbols spelled out and filler dropped.
struct HelpWords {
    /// The words that matter.
    let words: [String]
    /// All of it in lower case, for terms.
    private let plain: String

    /// Words that say nothing about the topic.
    private static let filler: Set<String> = Set("""
        ? a about an and are ask can commands could define definition do does explain for get help how i in is it me \
        mean means my of on please s show tell the this to use what whats which with work works you
        """.split(separator: " ").map(String.init))

    /// Prepares some words.
    ///
    /// - Parameters:
    ///   - text: The words.
    ///   - keepsFiller: Whether to keep words such as "what is" (default `false`).
    init(_ text: String, keepsFiller: Bool = false) {
        plain = text.lowercased()
        words = Self.split(text).filter { keepsFiller || !Self.filler.contains($0) }
    }

    /// Whether a name is the same but for spaces, case and punctuation: "phi st" is "Φ_ST".
    ///
    /// - Parameter name: The name.
    /// - Returns: Whether they are the same.
    func isSame(as name: String) -> Bool { words.joined() == Self.split(name).joined() }

    /// How many of the words some texts have, as words or their beginnings.
    ///
    /// - Parameter texts: The texts.
    /// - Returns: The number of words.
    func count(in texts: [String]) -> Int {
        let others = texts.flatMap(Self.split)
        return words.count { word in
            others.contains { $0 == word || (word.count > 2 && $0.hasPrefix(word))
                // "populations" finds "population".
                || (word.count > 4 && $0.count > 3 && word.hasPrefix($0)) }
        }
    }

    /// Whether some terms, a regular expression, are in the words.
    ///
    /// - Parameter terms: The regular expression; `nil` matches nothing.
    /// - Returns: Whether they are there.
    func matches(_ terms: String?) -> Bool {
        terms.map { plain.range(of: $0, options: .regularExpression) != nil } ?? false
    }

    /// The words of a text, with symbols spelled out.
    private static func split(_ text: String) -> [String] {
        var text = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        for (symbol, name) in [("φ", "phi"), ("ϕ", "phi"), ("θ", "theta"), ("′", "'"), ("’", "'"), ("'s ", " "),
                               // G′st isn't Gst.
                               ("g'st", "gprimest"), ("gst'", "gprimest"), ("gst prime", "gprimest"),
                               ("gst_prime", "gprimest")] {
            text = text.replacingOccurrences(of: symbol, with: name, options: .caseInsensitive)
        }
        // "Φ_ST" is one word, as "PhiST" is.
        return text.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.flatMap { word -> [String] in
            let parts = word.split(separator: "_").map(String.init)
            return parts.count > 1 && parts.allSatisfy { $0.count < 4 } ? [parts.joined()] : parts
        }
    }
}
