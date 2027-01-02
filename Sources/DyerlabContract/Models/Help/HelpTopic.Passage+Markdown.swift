//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic.Passage+Markdown.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension HelpTopic.Passage {

    /// Reads passages from Markdown, in which each begins with a level-two heading.
    ///
    /// ```swift
    /// HelpTopic.Passage.list("""
    ///     ## Reading it
    ///     It runs from 1 to the number of alleles.
    ///     """)
    /// ```
    ///
    /// - Parameter markdown: The text. As in Markdown, a line break is a space, and an empty line starts a paragraph.
    ///   Anything before the first heading is left out.
    /// - Returns: The passages, in order.
    static func list(_ markdown: String) -> [HelpTopic.Passage] {
        ("\n" + markdown).components(separatedBy: "\n## ").dropFirst().map { section in
            let lines = section.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            let paragraphs = (lines.count > 1 ? String(lines[1]) : "").components(separatedBy: "\n\n").map {
                $0.split(whereSeparator: \.isNewline).joined(separator: " ").trimmingCharacters(in: .whitespaces)
            }
            return HelpTopic.Passage(lines[0].trimmingCharacters(in: .whitespaces),
                                     paragraphs.filter { !$0.isEmpty }.joined(separator: "\n\n"))
        }
    }
}
