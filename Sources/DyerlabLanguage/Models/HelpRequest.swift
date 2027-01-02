//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpRequest.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A question about how something works, marked by a question mark in front as in R, or "help" alone.
///
/// The mark decides, not the wording: "? What is Ae" explains Ae, and "What is Ae?" estimates it.
public struct HelpRequest: Equatable, Sendable {
    /// What was asked, without the mark.
    public let words: String

    /// Reads the words typed.
    ///
    /// - Parameter prompt: The words.
    /// - Returns: `nil` if they don't ask for help.
    public init?(_ prompt: String) {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("?") {
            words = text.drop { $0 == "?" || $0.isWhitespace }.description
        } else if text.lowercased().trimmingCharacters(in: .punctuationCharacters) == "help" {
            words = ""
        } else {
            return nil
        }
    }

    /// Whether some words ask what something is, rather than for it to be done.
    ///
    /// - Parameter prompt: The words.
    /// - Returns: `true` for "What is a population graph?".
    public static func isDefinition(_ prompt: String) -> Bool {
        prompt.lowercased().contains(/^\s*(?:what(?:[’']s| is| are| does)|how do(?:es)?|define)\b/)
    }
}
