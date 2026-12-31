//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Provenance.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Where a result or dataset came from: enough to run the request again and get the same answer.
public struct Provenance: Codable, Hashable, Sendable {

    /// A choice of part of the dataset, made for one request and not kept as a dataset.
    public struct Step: Codable, Hashable, Sendable {
        /// The capability's id, such as `filter_populations`.
        public var capability: String
        /// Its settled options.
        public var arguments: CapabilityArguments

        /// Creates a step.
        ///
        /// - Parameters:
        ///   - capability: The capability's id.
        ///   - arguments: Its settled options.
        public init(capability: String, arguments: CapabilityArguments) {
            self.capability = capability
            self.arguments = arguments
        }
    }

    /// The dataset's id.
    public var dataset: String
    /// What was done to the dataset first, in order.
    public var steps: [Step]
    /// The capability's id.
    public var capability: String
    /// The settled options, defaults included.
    public var arguments: CapabilityArguments
    /// When it ran.
    public var date: Date

    /// Creates a provenance.
    ///
    /// - Parameters:
    ///   - dataset: The dataset's id.
    ///   - steps: What was done to the dataset first (default nothing).
    ///   - capability: The capability's id.
    ///   - arguments: The settled options.
    ///   - date: When it ran (default now).
    public init(dataset: String, steps: [Step] = [], capability: String, arguments: CapabilityArguments,
                date: Date = .now) {
        self.dataset = dataset
        self.steps = steps
        self.capability = capability
        self.arguments = arguments
        self.date = date
    }

    /// Reads a provenance. One saved before there were steps has none.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` if a part is missing.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(dataset: try container.decode(String.self, forKey: .dataset),
                  steps: try container.decodeIfPresent([Step].self, forKey: .steps) ?? [],
                  capability: try container.decode(String.self, forKey: .capability),
                  arguments: try container.decode(CapabilityArguments.self, forKey: .arguments),
                  date: try container.decode(Date.self, forKey: .date))
    }
}
