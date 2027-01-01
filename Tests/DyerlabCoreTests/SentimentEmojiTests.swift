//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SentimentEmojiTests.swift
//  DyerlabCoreTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import DyerlabCore

@Suite("Double.sentimentEmoji")
struct SentimentEmojiTests {

    @Test("maps the ends and the middle of the scale")
    func endpoints() {
        #expect((-1.0).sentimentEmoji == "🤬")
        #expect(0.0.sentimentEmoji == "😶")
        #expect(1.0.sentimentEmoji == "😍")
    }

    @Test("clamps out-of-range and infinite scores", arguments: [1.19, 5.0, Double.infinity])
    func clampsHigh(score: Double) {
        #expect(score.sentimentEmoji == "😍")
        #expect((-score).sentimentEmoji == "🤬")
    }

    @Test("rounds to the nearest tenth, symmetrically")
    func rounding() {
        #expect(0.04.sentimentEmoji == "😶")
        #expect(0.06.sentimentEmoji == "😌")
        #expect((-0.06).sentimentEmoji == "😑")
    }

    @Test("returns an empty string for NaN instead of crashing")
    func nan() {
        #expect(Double.nan.sentimentEmoji == "")
    }
}
