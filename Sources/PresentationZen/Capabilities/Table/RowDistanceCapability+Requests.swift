//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RowDistanceCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension RowDistanceCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bdistances?\b.*\brows?\b|\brows?\b.*\bdistances?\b|\bdistance matrix from\b"#),
    ]

    /// Reads its options.
    ///
    /// - Parameter words: The words.
    /// - Returns: The options they give.
    static func options(from words: RequestWords) -> [String: JSONValue] {
        words.names(.columns).isEmpty ? [:] : ["columns": .list(words.names(.columns))]
    }

    /// Requests it answers.
    static let examples = [
        RequestExample("Make a distance matrix from latitude and longitude",
                       ["columns": .list(["latitude", "longitude"])]),
        RequestExample("Distances between rows from latitude and longitude",
                       ["columns": .list(["latitude", "longitude"])]),
    ]
}
