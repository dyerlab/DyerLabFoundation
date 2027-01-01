//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityDescription+Help.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension CapabilityDescription {

    /// Whether one of the options can be a value.
    ///
    /// - Parameter value: The value.
    /// - Returns: Whether an option offers it.
    func offers(_ value: String) -> Bool {
        parameters.contains { parameter in
            switch parameter.values {
            case .choice(let choices), .choiceOrName(let choices, _): choices.contains { $0.value == value }
            default: false
            }
        }
    }
}
