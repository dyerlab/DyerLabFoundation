//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StoredCard.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

/// One result of a stored request.
public struct StoredCard: Sendable, Identifiable {

    /// What a card shows.
    public enum Content: Sendable {
        /// A result.
        case result(ResultDocument)
        /// The dataset's graph on a map, drawn from the dataset itself.
        case map
        /// Something this version can't read. It stays in the file.
        case unreadable
        /// Help on something, which the app writes when it shows it.
        case help(HelpReference)
    }

    /// Its identity.
    public var id: UUID
    /// What it shows.
    public var content: Content
    /// The id of the dataset it made, if any.
    public var madeDataset: String?
    /// When it was made.
    public var createdAt: Date

    /// Creates a card.
    ///
    /// - Parameters:
    ///   - id: Its identity (default new).
    ///   - content: What it shows.
    ///   - madeDataset: The id of the dataset it made (default none).
    ///   - createdAt: When it was made (default now).
    public init(id: UUID = UUID(), content: Content, madeDataset: String? = nil, createdAt: Date = .now) {
        self.id = id
        self.content = content
        self.madeDataset = madeDataset
        self.createdAt = createdAt
    }
}
