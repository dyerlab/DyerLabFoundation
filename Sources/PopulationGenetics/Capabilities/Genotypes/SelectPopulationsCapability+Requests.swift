//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SelectPopulationsCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension SelectPopulationsCapability {

    /// Requests it answers.
    static let examples = [
        RequestExample("Leave out population 32", ["action": .string("remove"), "populations": .list(["32"])]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Summarize the populations",
    ]
}
