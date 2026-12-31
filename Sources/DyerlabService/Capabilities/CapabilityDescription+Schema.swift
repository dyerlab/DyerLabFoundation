//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityDescription+Schema.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

public extension CapabilityDescription {

    /// What a language model is told: the question answered, what to use instead, other words and an example.
    var guidance: String {
        var parts = [summary]
        if let isNotFor { parts.append("Not for: \(isNotFor)") }
        if !synonyms.isEmpty { parts.append("Also called: \(synonyms.joined(separator: ", ")).") }
        parts.append("Example: “\(example)”.")
        let needs = requirements.map { "at least \($0.minimum) \($0.fact.title)" }
        parts.append("Works on a \(accepts.rawValue) dataset"
                     + (needs.isEmpty ? "." : " with \(needs.joined(separator: " and "))."))
        if let makes { parts.append("Makes a new \(makes.rawValue) dataset; the original is unchanged.") }
        return parts.joined(separator: " ")
    }

    /// The request's JSON Schema (2020-12): the dataset and every option, with nothing else allowed.
    var inputSchema: JSONValue {
        var properties: [String: JSONValue] = [
            "dataset": .object(["type": .string("string"),
                                "description": .string("The id of an open \(accepts.rawValue) dataset, such as d1.")]),
        ]
        var required = ["dataset"]
        for parameter in parameters {
            properties[parameter.name] = parameter.schema
            if parameter.whenOmitted == .required { required.append(parameter.name) }
        }
        return .object(["type": .string("object"), "properties": .object(properties),
                        "required": .array(required.map(JSONValue.string)), "additionalProperties": .bool(false)])
    }
}
