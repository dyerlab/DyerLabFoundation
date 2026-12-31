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
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension HelpTopic {

    /// Writes the topic on an analysis from its description, with what has been written about it by hand.
    ///
    /// - Parameters:
    ///   - description: The analysis.
    ///   - topics: The ids of the topics on its options' values, by value.
    ///   - titles: The titles of the analyses, by id. Descriptions name them by id, which is for models.
    init(_ description: CapabilityDescription, topics: [String: String], titles: [String: String]) {
        func named(_ text: String) -> String {
            text.replacing(/[a-z]+(?:_[a-z]+)+/) { match in
                titles[String(match.output)].map { "“\($0)”" } ?? String(match.output)
            }
        }
        var passages = Self.guidance[description.id] ?? []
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
                  examples: [description.example] + (Self.furtherExamples[description.id] ?? []))
    }

    /// When to use an analysis and what it assumes, by capability id.
    private static let guidance: [String: [Passage]] = [
        "genetic_structure": [
            Passage("Choosing a statistic", "Φ_ST is the default, overall and by locus. Use θ to compare with "
                    + "published Fst. At loci with many alleles, use G′st or Dest instead of Gst, which can’t get "
                    + "large there however different the populations are."),
            Passage("What it assumes", "The populations were chosen before looking at the genotypes, individuals were "
                    + "sampled at random within them, and the loci are codominant and independent of one another."),
        ],
    ]

    /// Requests to try besides an analysis's own example, by capability id.
    private static let furtherExamples: [String: [String]] = [
        "genetic_diversity": ["Plot Fis ~ Ho", "Plot Fis ~ Ho by population",
                              "Plot the distribution of Fis across populations"],
        "genetic_structure": ["Estimate theta", "Plot the density of G'st", "Phi_ST by locus"],
    ]
}

extension CapabilityDescription {

    /// Whether one of the options can be a value.
    func offers(_ value: String) -> Bool {
        parameters.contains { parameter in
            switch parameter.values {
            case .choice(let choices), .choiceOrName(let choices, _): choices.contains { $0.value == value }
            default: false
            }
        }
    }
}
