//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeComponentsCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GenotypeComponentsCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bpca\b|principal components?|\bordination\b"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "components": [#"(\d+)\s*(?:principal )?(?:components?|axes|pcs?)\b"#],
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Run a PCA on the genotypes"),
        RequestExample("PCA with 4 components", ["components": .integer(4)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Find 3 genetic clusters",
    ]
}
