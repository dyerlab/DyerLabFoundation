//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Order.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The order a result is read in: its figures and tables as the analysis lists them, any warnings, then its Methods and
/// Results.
public extension ResultDocument {

    /// The figures and tables, in the order the analysis lists them, which is the order to show them in.
    ///
    /// The analysis knows which one answers the question: a variance table comes before the permutations that test it,
    /// and a scatter plot before the correlation it shows.
    var exhibits: [Block] { blocks.filter { if case .text = $0 { false } else { true } } }

    /// The notes that change how to read the figures and tables. They should always be in view.
    var warnings: [String] { texts(.warning) }

    /// The Results, in paragraphs: the passage for a manuscript, anything else said, then the notes. May be empty.
    var resultsParagraphs: [String] {
        let said = blocks.compactMap { if case .text(let text) = $0 { text } else { nil } }
        return ([results] + said + texts(.result)).filter { !$0.isEmpty }
    }

    /// The Methods, in paragraphs: the passage for a manuscript, then the notes. May be empty.
    var methodsParagraphs: [String] { ([methods] + texts(.method)).filter { !$0.isEmpty } }

    /// The first sentence of the Results, which is the answer in short, or `nil` if there are none.
    var answer: String? {
        guard let first = resultsParagraphs.first else { return nil }
        var sentence: String?
        first.enumerateSubstrings(in: first.startIndex..., options: [.bySentences, .localized]) { text, _, _, stop in
            sentence = text?.trimmingCharacters(in: .whitespacesAndNewlines)
            stop = true
        }
        return sentence ?? first
    }

    /// The notes of one kind.
    private func texts(_ kind: ResultNote.Kind) -> [String] { notes.filter { $0.kind == kind }.map(\.text) }
}
