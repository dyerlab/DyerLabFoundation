//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LinearRegressionCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension LinearRegressionCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bregress|\blinear model\b"#),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        let columns = words.names(.columns)
        var options: [String: JSONValue] = [:]
        options["response"] = columns.first.map(JSONValue.string)
        if columns.count > 1 { options["predictors"] = .list(Array(columns.dropFirst())) }
        return options
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Regress He on latitude and longitude",
                       ["predictors": .list(["latitude", "longitude"]), "response": .string("He")]),
        RequestExample("Linear model of He on latitude",
                       ["predictors": .list(["latitude"]), "response": .string("He")]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Is latitude correlated with He?",
    ]
}
