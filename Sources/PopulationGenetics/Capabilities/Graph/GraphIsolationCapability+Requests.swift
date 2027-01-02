//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphIsolationCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphIsolationCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(GeneticTerms.isolation),
        RequestCue(#"\bcgd\b|conditional genetic|\bgraph distances?\b|genetic distances?"#, RequestTerms.space),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Does cGD increase with geographic distance?"),
        RequestExample("Isolation by graph distance"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Compute cGD between all nodes",
    ]
}
