//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityWords.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

/// Reads which diversity statistics some words name, for estimates of them and for graphs and maps that show them.
package enum DiversityWords {

    /// The minor allele frequency.
    package static let minorAllele = #"\bmaf\b|\bminor allele frequenc"#

    /// The diversity statistics the words name.
    ///
    /// - Parameter words: The words.
    /// - Returns: The values options have for them.
    package static func statistics(in words: RequestWords) -> [String] {
        // "observed instead of expected" asks only for observed.
        var text = words
        _ = text.take(#"(?:instead of|rather than|not) (?:expected|observed|he|ho)\b"#)
        var statistics: [String] = []
        let isEffective = text.take(#"effective(?: number of)? alleles?(?: numbers?)?|effective number|\bae\b"#) != nil
        let isCommon = text.take(#"\ba95\b|\bcommon alleles\b"#) != nil
        if text.contains(#"richness|\balleles\b"#) { statistics.append("A") }
        if isCommon { statistics.append("A95") }
        if isEffective { statistics.append("Ae") }
        let isObserved = text.contains(#"\bobserved\b|\bho\b"#)
        let isExpected = text.contains(#"\bexpected\b|\bhe\b|\bgene diversity\b"#)
        let isBoth = text.contains("heterozyg") && !isObserved && !isExpected
        if isObserved || isBoth { statistics.append("Ho") }
        if isExpected || isBoth { statistics.append("He") }
        if text.contains(#"\bf[_ -]?is\b|\binbre"#) { statistics.append("Fis") }
        if text.contains(#"\bshannon\b"#) { statistics.append("Sh") }
        if text.contains(#"\bpe\b|\bpolymorphic index\b"#) { statistics.append("Pe") }
        if text.contains(#"\bpex\b|\bexclusion probabilit|\bpaternity exclusion\b"#) { statistics.append("Pex") }
        if text.contains(minorAllele) { statistics.append("MAF") }
        return statistics
    }

    /// What the circles of a map or a graph are to show.
    ///
    /// - Parameters:
    ///   - words: The words.
    ///   - fact: The dataset's own numbers, which come first.
    ///   - individuals: The value for the number of individuals.
    /// - Returns: The sizes named. More than one is for the reader to refuse.
    package static func sizes(in words: RequestWords, _ fact: DatasetFact, individuals: String) -> [String] {
        if !words.names(fact).isEmpty { return words.names(fact) }
        var sizes = statistics(in: words)
        // "A" is also a word, so it has to follow "by".
        if sizes.isEmpty, words.contains(#"\b(?:by|to) (?-i:A)\b"#) { sizes = ["A"] }
        if sizes.isEmpty, words.contains(#"\bdiversity\b"#) { sizes = ["He"] }
        if words.contains(RequestTerms.individuals) { sizes.append(individuals) }
        return sizes
    }
}
