//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestWords+Leftovers.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

extension RequestWords {

    /// The first word left with a digit in it, which nothing understood; counts such as "all 20 loci" don't count.
    var leftover: String? {
        var text = self
        // The number of common alleles is a statistic, not a name.
        while text.take(#"\ba95\b"#) != nil {}
        while text.take(#"\b(?:all|the|these|those|my)?\s*"#
            + #"\d+\s+(?:loci|populations|pops|individuals|nodes|edges)\b"#) != nil {}
        return text.firstMatch(#"[\w.'-]*\d[\w.'-]*"#)
    }

    /// Whether anything is left besides words that only introduce a condition, such as "all populations where".
    var hasUnfamiliarWords: Bool {
        var text = self
        while text.take(#"\b(?:please|just|show|give|get|make|me|i|want|a|an|new|notebook|dataset|data|set|"#
            + #"all|the|my|these|"#
            + #"those|any|every|pop(?:ulation)?s?|sites?|individuals?|samples?|genotypes?|loci|where|whose|which|that|"#
            + #"with|for|from|in|of|at|is|are|has|have|and|or|not|than|degrees?|decimal|met(?:er|re)s?|"#
            + #"feet|ft|km|mm|cm)\b"#) != nil {}
        return text.contains(#"[a-z]{2,}"#)
    }
}
