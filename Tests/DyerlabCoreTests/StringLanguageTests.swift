//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StringLanguageTests.swift
//  DyerlabCoreTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import DyerlabCore

@Suite("String language extensions")
struct StringLanguageTests {

    @Test("counts words, sentences, and paragraphs")
    func counts() {
        let text = "The river was high. We saw two herons.\n\nThen it rained."
        #expect(text.words == 11)
        #expect(text.sentences == 3)
        #expect(text.paragraphs == 2)
    }

    @Test("blank lines don't add a negative sentence score")
    func blankLines() {
        let oneParagraph = "I love this beautiful place."
        let withBlank = oneParagraph + "\n\n" + oneParagraph
        #expect(withBlank.sentenceLevelSentiment.count == 2)
        #expect(abs(withBlank.meanSentenceSentiment - oneParagraph.meanSentenceSentiment) < 0.01)
    }

    @Test("empty and whitespace-only text has no sentences and a neutral mean")
    func emptyText() {
        for text in ["", "   \n "] {
            #expect(text.sentenceLevelSentiment.isEmpty)
            #expect(text.meanSentenceSentiment == 0)
            #expect(text.ARI == 0)
        }
    }

    @Test("scores clearly positive and negative text with the right sign")
    func sentimentSign() {
        #expect("I love this beautiful, wonderful place.".sentiment > 0)
        #expect("This is a terrible, awful, miserable day.".sentiment < 0)
    }

    @Test("firstWord returns the text before the first space")
    func firstWord() {
        #expect("Belonging score".firstWord == "Belonging")
        #expect("".firstWord == "")
    }

    @Test("languageTags skips punctuation")
    func tags() {
        let tags = "Herons, egrets!".languageTags(scheme: .lexicalClass)
        #expect(tags.map(\.word) == ["Herons", "egrets"])
    }
}
