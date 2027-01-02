//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic+Capability.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import PresentationZen

extension HelpTopic {

    /// Writes the topic on an analysis from its description, examples and guidance.
    ///
    /// - Parameters:
    ///   - capability: The analysis.
    ///   - topics: The ids of the topics on its options' values, by value.
    ///   - titles: The titles of the analyses, by id. Descriptions name them by id, which is for models.
    init(_ capability: AnyCapability, topics: [String: String], titles: [String: String]) {
        let description = capability.description
        func named(_ text: String) -> String {
            text.replacing(/[a-z]+(?:_[a-z]+)+/) { match in
                titles[String(match.output)].map { "“\($0)”" } ?? String(match.output)
            }
        }
        var passages = Passage.list(capability.type.guidance)
        if let isNotFor = description.isNotFor { passages.append(Passage("What it isn’t for", named(isNotFor))) }
        let needs = description.requirements.map { ($0.minimum > 1 ? "at least \($0.minimum) " : "") + $0.fact.title }
            .joined(separator: " and ")
        passages.append(Passage("What it needs", "A \(description.accepts.rawValue) dataset"
                                + (needs.isEmpty ? "." : " with \(needs).")))
        if let kind = description.makes {
            passages.append(Passage("What it makes", "A new \(kind.rawValue) dataset. The one it starts from "
                                    + "doesn’t change."))
        }
        self.init(id: description.id, title: description.title, synonyms: description.synonyms,
                  summary: named(description.summary), passages: passages,
                  options: description.parameters.map { HelpOption($0, topics: topics) },
                  examples: capability.type.examples.filter(\.isShown).map(\.words))
    }
}
