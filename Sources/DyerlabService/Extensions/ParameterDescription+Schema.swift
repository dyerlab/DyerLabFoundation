//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterDescription+Schema.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension ParameterDescription {

    /// The option's JSON Schema. The dataset's own names can't be listed here, as the schema is the same for every
    /// dataset, so the description says where to find them.
    var schema: JSONValue {
        var text = summary
        var item: [String: JSONValue]
        switch values {
        case .choice(let choices):
            item = ["type": .string("string"), "enum": .array(choices.map { .string($0.value) })]
            text += Self.list(choices)
        case .integer(let range):
            item = ["type": .string("integer"), "minimum": .integer(range.lowerBound),
                    "maximum": .integer(range.upperBound)]
        case .number(let range):
            item = ["type": .string("number")]
            if range.lowerBound > -.greatestFiniteMagnitude { item["minimum"] = .number(range.lowerBound) }
            if range.upperBound < .greatestFiniteMagnitude { item["maximum"] = .number(range.upperBound) }
        case .flag: item = ["type": .string("boolean")]
        case .names(let fact):
            item = ["type": .string("string")]
            text += " Use the dataset’s own \(fact.title), listed by describe_dataset."
        case .choiceOrName(let choices, let fact):
            item = ["type": .string("string")]
            text += Self.list(choices) + " Or one of the dataset’s own \(fact.title), if describe_dataset lists any."
        case .dataset(let kind):
            item = ["type": .string("string")]
            text += " Give the id of an open \(kind.rawValue) dataset."
        }
        var schema: [String: JSONValue] = allowsSeveral
            ? ["type": .string("array"), "items": .object(item), "minItems": .integer(1)] : item
        switch whenOmitted {
        case .required: break
        case .uses(let value): schema["default"] = value.json
        case .means(let meaning), .usesIfNeeded(let meaning): text += " If left out: \(meaning)."
        }
        schema["description"] = .string(text)
        return .object(schema)
    }

    /// The choices in words, with the other names for each.
    private static func list(_ choices: [ParameterChoice]) -> String {
        " " + choices.map { choice in
            let others = choice.synonyms.isEmpty ? "" : " (\(choice.synonyms.joined(separator: ", ")))"
            return "\(choice.value): \(choice.title)\(others)"
        }.joined(separator: "; ") + "."
    }
}
