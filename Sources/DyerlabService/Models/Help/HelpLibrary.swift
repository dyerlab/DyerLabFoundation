//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpLibrary.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import PresentationZen

/// Everything a person can ask about, and what finds it.
///
/// ```swift
/// let help = HelpLibrary(.standard)
/// help.find("What is Ae").topics.first?.title   // "Ae, the effective number of alleles"
/// ```
public struct HelpLibrary: Sendable {
    /// The topics: how to ask, then the analyses, then the statistics.
    public let topics: [HelpTopic]
    /// The analyses there are.
    private let catalog: CapabilityCatalog
    /// The analyses there aren't.
    private let unavailable: [UnavailableAnalysis]

    /// Creates the help for a catalog.
    ///
    /// - Parameters:
    ///   - catalog: The capabilities, each of which gets a topic.
    ///   - unavailable: What it doesn't offer (default ``UnavailableAnalysis/standard``).
    public init(_ catalog: CapabilityCatalog, unavailable: [UnavailableAnalysis] = UnavailableAnalysis.standard) {
        self.catalog = catalog
        self.unavailable = unavailable
        let descriptions = catalog.capabilities.map(\.description)
        let explained = catalog.capabilities.flatMap { $0.type.explains }
        let values = Dictionary(explained.flatMap { topic in Self.values(of: topic).map { ($0, topic.id) } }) { $1 }
        let titles = Dictionary(uniqueKeysWithValues: descriptions.map { ($0.id, $0.title) })
        let statistics = explained.map { topic in
            var topic = topic
            let values = Self.values(of: topic), related = topic.related
            topic.related += descriptions.filter { description in values.contains { description.offers($0) } }.map(\.id)
                .filter { !related.contains($0) }
            return topic
        }
        topics = [.home, .unavailable(unavailable)] + catalog.capabilities.map {
            HelpTopic($0, topics: values, titles: titles)
        } + statistics
    }

    /// The values of options that a statistic's topic explains.
    private static func values(of topic: HelpTopic) -> [String] {
        [topic.id.replacing("statistic.", with: "")] + topic.values
    }

    /// Finds a topic.
    ///
    /// - Parameter id: Its id, or `statistic.` and any value the topic explains. A capability's
    ///   earlier id finds the topic of the one that replaced it.
    /// - Returns: The topic, or `nil` if there is none.
    public subscript(id id: String) -> HelpTopic? {
        topics.first { $0.id == id } ?? topics.first { $0.values.contains { "statistic.\($0)" == id } }
            ?? catalog[id: id].flatMap { new in topics.first { $0.id == new.description.id } }
    }

    // MARK: - Finding

    /// What some words found.
    public struct Match: Hashable, Sendable {
        /// The topics, best first.
        public var topics: [HelpTopic]
        /// Whether they fit all the words, rather than being the closest there are.
        public var isClose: Bool

        /// The topic, if the words found just one.
        public var only: HelpTopic? { isClose && topics.count == 1 ? topics[0] : nil }
    }

    /// The most topics a search lists.
    private static let mostTopics = 8

    /// Finds the topics some words ask about.
    ///
    /// - Parameter words: The words, such as "What is Ae". Words such as "what is" are ignored.
    /// - Returns: One topic if the words name it, several if they fit several. No words, or "help", finds the topic on
    ///   how to ask.
    public func find(_ words: String) -> Match {
        let asked = HelpWords(words)
        guard !asked.words.isEmpty else { return Match(topics: [.home], isClose: true) }
        let named = topics.filter { topic in
            ([topic.id, topic.title] + topic.synonyms).contains { asked.isSame(as: $0) }
        }
        // Two kinds of dataset can each have an analysis of the same name.
        if !named.isEmpty { return Match(topics: named, isClose: true) }
        if unavailable.contains(where: { asked.matches($0.terms) }), let topic = self[id: HelpTopic.unavailableID] {
            return Match(topics: [topic], isClose: true)
        }
        // By name, then by what the topic says, then by an option of an analysis.
        let texts: [(HelpTopic) -> [String]] = [
            { [$0.title] + $0.synonyms }, { [$0.title, $0.summary] + $0.synonyms },
            { $0.options.flatMap { [$0.name] + $0.choices.flatMap { [$0.value, $0.title] } } },
        ]
        for text in texts {
            let found = topics.filter { asked.count(in: text($0)) == asked.words.count }
            if !found.isEmpty { return Match(topics: Array(found.prefix(Self.mostTopics)), isClose: true) }
        }
        let scores = topics.map { topic in asked.count(in: texts.flatMap { $0(topic) }) }
        let best = scores.max() ?? 0
        let closest = best == 0 ? [] : zip(topics, scores).filter { $0.1 == best }.map(\.0)
        return Match(topics: Array(closest.prefix(Self.mostTopics)), isClose: false)
    }
}
