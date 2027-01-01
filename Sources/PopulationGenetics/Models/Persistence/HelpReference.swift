//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpReference.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A question about how something works, as a data file keeps it: what was asked, but not the answer.
///
/// The answer comes from the app each time it is shown, so help can be corrected without touching anyone's files.
public struct HelpReference: Codable, Hashable, Sendable {
    /// The id of the topic shown, or `nil` if the words fitted several.
    public var topic: String?
    /// The words asked, which find an answer if there is no longer such a topic.
    public var words: String

    /// Creates a reference.
    ///
    /// - Parameters:
    ///   - topic: The id of the topic shown (default `nil`, several).
    ///   - words: The words asked.
    public init(topic: String? = nil, words: String) {
        self.topic = topic
        self.words = words
    }
}
