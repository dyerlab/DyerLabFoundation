//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic+General.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

extension HelpTopic {

    /// How to ask for things: the topic shown for `?` alone.
    static let home = HelpTopic(
        id: homeID, title: "Asking for things", synonyms: ["getting started", "asking", "help"],
        summary: "Type what you want done, in your own words. Every result says which settings it used, so check that "
            + "line.",
        passages: [
            Passage("Get help", "Start with a question mark: “? genetic structure” explains an analysis and “? Ae” a "
                    + "statistic. Without it, “What is Ae?” estimates Ae from your data. The “…” menu on a result has "
                    + "help on the analysis that made it."),
            Passage("Change the last result", "Follow it with just the change: “now by locus”, “instead with 9999 "
                    + "permutations”."),
            Passage("Fold cards", "Click the symbol beside a card’s title, or type “collapse all”, “collapse help”, "
                    + "“collapse all but the last” or “expand results”."),
            Passage("Plot one thing by another", "Write it as Y ~ X: “plot Ae ~ population”."),
        ])

    /// What isn't offered.
    ///
    /// - Parameter analyses: The analyses.
    /// - Returns: The topic that lists them.
    static func unavailable(_ analyses: [UnavailableAnalysis]) -> HelpTopic {
        let notes = analyses.compactMap(\.note).joined(separator: " ")
        return HelpTopic(id: unavailableID, title: "What isn’t available", synonyms: ["not available", "unavailable"],
                         summary: "These aren’t offered yet: \(analyses.map(\.title).joined(separator: "; ")).",
                         passages: notes.isEmpty ? [] : [Passage("Not to be confused", notes)])
    }
}
