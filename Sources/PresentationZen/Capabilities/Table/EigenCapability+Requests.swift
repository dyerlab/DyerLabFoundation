//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EigenCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension EigenCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\beigen"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "vectors": [#"(\d+)\s*(?:eigen)?vectors?\b"#],
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Find the eigenvalues of this matrix"),
        RequestExample("Show 3 eigenvectors", ["vectors": .integer(3)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Run a PCA of the columns",
    ]
}
