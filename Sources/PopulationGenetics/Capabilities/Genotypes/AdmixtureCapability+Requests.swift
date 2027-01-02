//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension AdmixtureCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\badmix|\bcluster\w*|\bancestral\b|\bk (?:= ?|from )?\d+|\bk ?= ?\d+"#),
    ]

    /// The ways its numbers are written.
    static let numberPatterns = [
        "clusters": [#"\bk\s*=\s*(\d+)"#, #"(\d+)\s*(?:genetic |ancestral )*(?:clusters?|groups?|populations?)\b"#],
        "starts": [#"(\d+)\s*(?:random )?starts?\b"#],
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Find 3 genetic clusters", ["clusters": .integer(3)]),
        RequestExample("Admixture with K = 2", ["clusters": .integer(2)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Run a PCA on the genotypes",
    ]
}
