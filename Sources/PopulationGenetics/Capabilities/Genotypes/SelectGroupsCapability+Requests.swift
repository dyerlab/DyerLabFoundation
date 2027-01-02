//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SelectGroupsCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension SelectGroupsCapability {

    /// Requests it answers.
    static let examples = [
        RequestExample("Keep populations where Cluster is SON-B",
                       ["action": .string("keep"), "grouping": .string("Cluster"), "groups": .list(["SON-B"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "AMOVA by Cluster",
    ]
}
