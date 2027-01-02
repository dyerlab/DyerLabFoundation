//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GraphDistancesCapability+Requests.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GraphDistancesCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bcgd\b|conditional genetic|\bdistances?\b"#, yieldsTo: ["isolation_by_graph_distance"]),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Compute cGD between all nodes"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Does cGD increase with geographic distance?",
    ]
}
