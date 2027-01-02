//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PrincipalComponentsCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension PrincipalComponentsCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bpca\b|principal components?"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "components": [#"(\d+)\s*(?:principal )?(?:components?|axes|pcs?)\b"#],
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
        RequestExample("Run a PCA of the climate columns"),
        RequestExample("PCA of latitude, longitude and He", ["columns": .list(["latitude", "longitude", "He"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Find the eigenvalues of this matrix",
    ]
}
