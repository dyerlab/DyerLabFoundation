//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FilterLociCapability+Requests.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension FilterLociCapability {

    /// Requests it answers.
    static let examples = [
        RequestExample("Filter loci by MAF > 0.05",
                       ["action": .string("keep"), "comparison": .string("greater_than"), "quantity": .string("MAF"),
                        "value": .number(0.05)]),
        RequestExample("Filter loci where theta < 1",
                       ["action": .string("keep"), "comparison": .string("less_than"), "quantity": .string("theta"),
                        "value": .number(1.0)]),
        RequestExample("Remove loci where theta is between 0.499 and 0.501",
                       ["action": .string("remove"), "comparison": .string("between"), "quantity": .string("theta"),
                        "upper": .number(0.501), "value": .number(0.499)]),
        RequestExample("Filter loci by Ae > 1.105",
                       ["action": .string("keep"), "comparison": .string("greater_than"), "quantity": .string("Ae"),
                        "value": .number(1.105)]),
    ]

    /// Requests easily mistaken for one it answers.
    static let counterexamples = [
        "Plot MAF by locus",
        "Estimate theta by locus",
    ]
}
