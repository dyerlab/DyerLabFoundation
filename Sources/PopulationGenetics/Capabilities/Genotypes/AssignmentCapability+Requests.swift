//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension AssignmentCapability {

    /// The words that ask for it.
    static let cues = [
        RequestCue(#"\bassign|\bimmigrants?\b|\bmigrants?\b"#),
    ]

    /// Requests it answers.
    static let examples = [
        RequestExample("Which individuals look like migrants?"),
        RequestExample("Assign individuals to populations"),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Find 3 genetic clusters",
    ]
}
