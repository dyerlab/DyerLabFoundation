//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StoredRequest.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

/// A request made of a dataset, in the user's words, and what came of it.
public struct StoredRequest: Equatable, Sendable, Identifiable {
    /// Its identity.
    public var id: UUID
    /// The id of the dataset it was made of.
    public var dataset: String
    /// The user's words.
    public var prompt: String
    /// Why it wasn't carried out, or only in part; `nil` if it was.
    public var problem: String?
    /// The last capability the words asked for, if they asked for one.
    public var capability: String?
    /// The options the words gave it.
    public var options: [String: JSONValue]
    /// Its results, one for each step.
    public var cards: [StoredCard]
    /// When it was made.
    public var createdAt: Date

    /// Creates a request.
    ///
    /// - Parameters:
    ///   - id: Its identity (default new).
    ///   - dataset: The id of the dataset it was made of.
    ///   - prompt: The user's words.
    ///   - problem: Why it wasn't carried out (default `nil`, it was).
    ///   - capability: The last capability asked for (default none).
    ///   - options: The options given (default none).
    ///   - cards: Its results (default none).
    ///   - createdAt: When it was made (default now).
    public init(id: UUID = UUID(), dataset: String, prompt: String, problem: String? = nil, capability: String? = nil,
                options: [String: JSONValue] = [:], cards: [StoredCard] = [], createdAt: Date = .now) {
        self.id = id
        self.dataset = dataset
        self.prompt = prompt
        self.problem = problem
        self.capability = capability
        self.options = options
        self.cards = cards
        self.createdAt = createdAt
    }

    /// Whether two requests are the same one, saved with the same results.
    ///
    /// - Parameters:
    ///   - first: A request.
    ///   - second: Another request.
    /// - Returns: `true` if everything but the time matches, comparing results by their ids.
    public static func == (first: StoredRequest, second: StoredRequest) -> Bool {
        first.id == second.id && first.prompt == second.prompt && first.problem == second.problem
            && first.dataset == second.dataset && first.capability == second.capability
            && first.options == second.options && first.cards.map(\.id) == second.cards.map(\.id)
    }
}
