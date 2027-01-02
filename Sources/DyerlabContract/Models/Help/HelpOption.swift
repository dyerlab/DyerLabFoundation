//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpOption.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//


/// One option of an analysis, as help shows it.
public struct HelpOption: Hashable, Sendable, Identifiable {

    /// One of the values an option can take.
    public struct Choice: Hashable, Sendable, Identifiable {
        /// The value, as the request line shows it.
        public var value: String
        /// What it is.
        public var title: String
        /// The id of the topic that explains it, if there is one.
        public var topic: String?
        /// The value.
        public var id: String { value }
    }

    /// Its name, as the request line shows it.
    public var name: String
    /// What it is.
    public var summary: String
    /// The values it can take, if they are a fixed set.
    public var choices: [Choice]
    /// The values it can take, if they aren't, such as "a whole number from 0 to 99999".
    public var range: String?
    /// What happens without it, or `nil` if it is needed.
    public var omitted: String?
    /// Its name.
    public var id: String { name }

    /// Describes an option.
    ///
    /// - Parameters:
    ///   - parameter: The option.
    ///   - topics: The ids of the topics on values, by value.
    package init(_ parameter: ParameterDescription, topics: [String: String]) {
        name = parameter.name
        summary = parameter.summary
        switch parameter.values {
        case .choice(let choices), .choiceOrName(let choices, _):
            self.choices = choices.map { Choice(value: $0.value, title: $0.title, topic: topics[$0.value]) }
        default: choices = []
        }
        switch parameter.values {
        case .choice: range = nil
        case .choiceOrName(_, let fact): range = "or one of the dataset’s \(fact.title)"
        default: range = parameter.allowed(in: nil)
        }
        omitted = switch parameter.whenOmitted {
        case .required: nil
        case .uses(let value): value.description
        case .means(let meaning), .usesIfNeeded(let meaning): meaning
        }
    }
}
