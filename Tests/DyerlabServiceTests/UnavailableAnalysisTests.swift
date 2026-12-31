//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  UnavailableAnalysisTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen
import Testing
@testable import DyerlabService

/// What isn't offered, and names a dataset doesn't have.
struct UnavailableAnalysisTests {

    @Test func theListIsUsable() throws {
        let list = UnavailableAnalysis.standard
        #expect(Set(list.map(\.title)).count == list.count)
        for analysis in list {
            if let terms = analysis.terms { _ = try Regex(terms) }
        }
    }

    /// A capability that does one of these means the list is out of date.
    @Test func nothingListedIsOffered() throws {
        for analysis in UnavailableAnalysis.standard {
            guard let terms = analysis.terms else { continue }
            let words = try Regex(terms).ignoresCase()
            for capability in CapabilityCatalog.standard.capabilities {
                let title = capability.description.title
                #expect(title.firstMatch(of: words) == nil, "\(title) looks like \(analysis.title)")
            }
        }
    }

    @Test func aMissingNameIsMarked() async throws {
        let service = AnalysisService()
        let data = try await service.open(example: .arapat)
        let missing = await #expect(throws: RequestProblem.self) {
            try await service.run("genetic_diversity", on: data.id, options: ["loci": .string("L07")])
        }
        #expect(missing?.missingName == "L07" && missing?.message.contains("LTRS") == true)
        let wrong = await #expect(throws: RequestProblem.self) {
            try await service.run("genetic_diversity", on: data.id, options: ["by": .string("region")])
        }
        #expect(wrong != nil && wrong?.missingName == nil)
    }
}
