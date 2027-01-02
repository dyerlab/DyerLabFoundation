//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FilterPopulationsCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension FilterPopulationsCapability {

    /// Requests it answers.
    static let examples = [
        RequestExample("Keep populations north of 33 degrees",
                       ["action": .string("keep"), "comparison": .string("greater_than"),
                        "quantity": .string("latitude"), "value": .number(33.0)]),
        RequestExample("Filter populations where N > 4",
                       ["action": .string("keep"), "comparison": .string("greater_than"),
                        "quantity": .string("individuals"), "value": .number(4.0)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot He by latitude",
    ]
}
