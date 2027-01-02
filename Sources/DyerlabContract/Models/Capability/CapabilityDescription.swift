//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityDescription.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Everything a menu, a language model or a reader needs to know to use a capability.
public struct CapabilityDescription: Codable, Hashable, Sendable, Identifiable {
    /// The name it is called by: lower case with underscores.
    public var id: String
    /// The name people see.
    public var title: String
    /// The question it answers.
    public var summary: String
    /// What it is easily mistaken for, and what to use instead.
    public var isNotFor: String?
    /// Other words for it.
    public var synonyms: [String]
    /// A request it answers.
    public var example: String
    /// The kind of dataset it works on.
    public var accepts: DatasetKind
    /// What the dataset must have.
    public var requirements: [DataRequirement]
    /// Its options.
    public var parameters: [ParameterDescription]
    /// The kind of dataset it makes, or `nil` if it only reports.
    public var makes: DatasetKind?

    /// Creates a description.
    ///
    /// - Parameters:
    ///   - id: The name it is called by: lower case with underscores.
    ///   - title: The name people see.
    ///   - summary: The question it answers.
    ///   - isNotFor: What it is easily mistaken for, and what to use instead (default `nil`).
    ///   - synonyms: Other words for it (default none).
    ///   - example: A request it answers.
    ///   - accepts: The kind of dataset it works on.
    ///   - requirements: What the dataset must have (default nothing).
    ///   - parameters: Its options (default none).
    ///   - makes: The kind of dataset it makes (default `nil`, none).
    public init(id: String, title: String, summary: String, isNotFor: String? = nil, synonyms: [String] = [],
                example: String, accepts: DatasetKind, requirements: [DataRequirement] = [],
                parameters: [ParameterDescription] = [], makes: DatasetKind? = nil) {
        self.id = id
        self.title = title
        self.summary = summary
        self.isNotFor = isNotFor
        self.synonyms = synonyms
        self.example = example
        self.accepts = accepts
        self.requirements = requirements
        self.parameters = parameters
        self.makes = makes
    }

    /// Why a dataset can't take the capability.
    ///
    /// - Parameter profile: The dataset's profile.
    /// - Returns: The reason, as a sentence, or `nil` if it can.
    public func obstacle(for profile: DatasetProfile) -> String? {
        guard profile.kind == accepts else {
            return "\(title) works on a \(accepts.rawValue) dataset, and this one is a "
                + "\(profile.kind.rawValue) dataset."
        }
        return requirements.lazy.compactMap { $0.obstacle(for: profile) }.first.map { "\(title) \($0)." }
    }

    /// The request in one line, with the options the caller left out marked, so a misreading shows.
    /// Those left out that mean “none”, or that the request doesn't need, aren't listed.
    ///
    /// - Parameters:
    ///   - arguments: The settled options.
    ///   - dataset: The dataset's name.
    /// - Returns: Such as `Diversity of Arapat · statistics: He · by: population (default)`.
    public func requestLine(_ arguments: CapabilityArguments, dataset: String) -> String {
        let options = parameters.compactMap { parameter -> String? in
            let value = arguments.values[parameter.name]?.description
            let isDefault = arguments.given.contains(parameter.name) ? "" : " (default)"
            // An extra that wasn't asked for would only lengthen the line.
            if case .means("none") = parameter.whenOmitted, value == nil { return nil }
            if case .usesIfNeeded = parameter.whenOmitted, value == nil { return nil }
            if case .means(let meaning) = parameter.whenOmitted, value == nil {
                return "\(parameter.name): \(meaning)\(isDefault)"
            }
            return "\(parameter.name): \(value ?? "")\(isDefault)"
        }
        return (["\(title) of \(dataset)"] + options).joined(separator: " · ")
    }
}
