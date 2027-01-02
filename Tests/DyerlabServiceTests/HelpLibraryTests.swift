//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpLibraryTests.swift
//  DyerlabServiceTests
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen
import Testing
@testable import DyerlabService

/// What can be asked about, and whether the words find it.
struct HelpLibraryTests {
    private let help = HelpLibrary(.standard)

    @Test func everyAnalysisHasATopic() throws {
        for description in CapabilityCatalog.standard.capabilities.map(\.description) {
            let topic = try #require(help[id: description.id])
            #expect(topic.options.map(\.name) == description.parameters.map(\.name))
            #expect(help.find(description.title).topics.map(\.id).contains(description.id), "\(description.title)")
        }
        #expect(help[id: "amova"]?.id == "genetic_structure")
    }

    /// Ids are for models; people see titles.
    @Test func topicsNameAnalysesByTitle() {
        for topic in help.topics {
            let text = ([topic.summary] + topic.passages.map(\.text)).joined(separator: " ")
            for id in CapabilityCatalog.standard.capabilities.map(\.description.id) where id.contains("_") {
                #expect(!text.contains(id), "\(topic.id) mentions \(id)")
            }
        }
    }

    @Test func linksLeadSomewhere() {
        #expect(Set(help.topics.map(\.id)).count == help.topics.count)
        for topic in help.topics {
            for id in topic.related + topic.options.flatMap(\.choices).compactMap(\.topic) {
                #expect(help[id: id] != nil, "\(topic.id) links to \(id)")
            }
        }
    }

    @Test(arguments: ["genetic_structure", "genetic_diversity"])
    func everyStatisticIsExplained(_ id: String) throws {
        let option = try #require(help[id: id]?.options.first { $0.name == "statistics" })
        #expect(!option.choices.isEmpty)
        for choice in option.choices { #expect(choice.topic != nil, "\(choice.value)") }
    }

    @Test(arguments: [
        ("", "home"), ("help", "home"), ("what can I do", "home"), ("Ae", "statistic.Ae"),
        ("What is Ae?", "statistic.Ae"), ("genetic structure", "genetic_structure"),
        ("how does genetic structure work", "genetic_structure"), ("AMOVA", "genetic_structure"),
        ("phi st", "statistic.phi_st_genotypes"), ("Φ_ST", "statistic.phi_st_genotypes"), ("Fst", "statistic.theta"),
        ("Gst", "statistic.gst"), ("G'st", "statistic.gst_prime"), ("G′st", "statistic.gst_prime"),
        ("Jost's D", "statistic.dest"), ("Fis", "statistic.f_is"), ("linkage", "unavailable"),
        ("effective population size", "unavailable"),
    ])
    func wordsFindTheirTopic(_ words: String, _ id: String) {
        let match = help.find(words)
        #expect(match.isClose && match.topics.map(\.id) == [id], "\(match.topics.map(\.id))")
    }

    @Test func otherWordsFindWhatIsClosest() {
        let several = help.find("distance")
        #expect(several.isClose && several.topics.count > 1)
#expect(help.find("He").only?.id == "statistic.He")
        // Help saved before Φ_ST of genotypes was the default still opens.
        #expect(help[id: "statistic.phi_st"]?.id == "statistic.phi_st_genotypes")
        #expect(!help.find("structure of zebras").isClose)
        #expect(help.find("xyzzy").topics.isEmpty)
    }
}
