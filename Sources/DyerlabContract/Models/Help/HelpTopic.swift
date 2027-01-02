//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Something a person can ask about: an analysis, a statistic, or how to do something.
///
/// Topics for analyses are written from their descriptions, so they say what the analyses do now.
public struct HelpTopic: Identifiable, Hashable, Sendable {

    /// A titled paragraph.
    public struct Passage: Hashable, Sendable {
        /// Its title.
        public var title: String
        /// Its text.
        public var text: String

        /// Creates a passage.
        ///
        /// - Parameters:
        ///   - title: Its title.
        ///   - text: Its text.
        public init(_ title: String, _ text: String) {
            self.title = title
            self.text = text
        }
    }

    /// Its lasting identity: a capability's id, or `statistic.` and a value such as `Ae`.
    public var id: String
    /// Its name.
    public var title: String
    /// Other words for it.
    public var synonyms: [String]
    /// What it is, in a sentence or two.
    public var summary: String
    /// What else there is to know.
    public var passages: [Passage]
    /// An analysis's options.
    public var options: [HelpOption]
    /// Requests to try.
    public var examples: [String]
    /// The ids of topics to read next.
    public var related: [String]
    /// Other values of options that a statistic's topic explains, besides the one in its id.
    public var values: [String]

    /// Creates a topic.
    ///
    /// - Parameters:
    ///   - id: Its lasting identity.
    ///   - title: Its name.
    ///   - synonyms: Other words for it (default none).
    ///   - summary: What it is.
    ///   - passages: What else there is to know (default nothing).
    ///   - options: An analysis's options (default none).
    ///   - examples: Requests to try (default none).
    ///   - related: The ids of topics to read next (default none).
    ///   - values: Other values of options that it explains (default none).
    public init(id: String, title: String, synonyms: [String] = [], summary: String, passages: [Passage] = [],
                options: [HelpOption] = [], examples: [String] = [], related: [String] = [],
                values: [String] = []) {
        self.id = id
        self.title = title
        self.synonyms = synonyms
        self.summary = summary
        self.passages = passages
        self.options = options
        self.examples = examples
        self.related = related
        self.values = values
    }

    /// The id of the topic shown for `?` alone.
    public static let homeID = "home"
    /// The id of the topic on what isn't offered.
    public static let unavailableID = "unavailable"
}
