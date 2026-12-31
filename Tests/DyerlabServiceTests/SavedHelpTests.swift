//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SavedHelpTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//


import Foundation
import PopulationGenetics
import PresentationZen
import Testing
@testable import DyerlabService

/// Help asked for in a thread.
struct SavedHelpTests {

    @Test func onlyTheQuestionIsSaved() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).dyerlab")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = ProjectStore()
        try await store.create(at: url, components: [.requests], projectName: "Help")
        let asked = [HelpReference(topic: "genetic_structure", words: "genetic structure"),
                     HelpReference(words: "distance")]
        for help in asked {
            try await store.appendRequest(StoredRequest(dataset: "d1", prompt: "? \(help.words)",
                                                        cards: [StoredCard(content: .help(help))]))
        }
        let read = try await store.requests().flatMap(\.cards).map(\.content).compactMap {
            if case .help(let help) = $0 { help } else { nil }
        }
        #expect(read == asked)
        await store.close()
    }
}
