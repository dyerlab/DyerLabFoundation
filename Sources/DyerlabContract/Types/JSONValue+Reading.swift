//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  JSONValue+Reading.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

package extension JSONValue {

    /// The list's values, or none if it isn't a list.
    var items: [JSONValue] { if case .array(let items) = self { items } else { [] } }

    /// The text, or `nil` if it isn't text.
    var text: String? { if case .string(let text) = self { text } else { nil } }

    /// The number, or `nil` if it isn't a number.
    var double: Double? {
        switch self {
        case .integer(let value): Double(value)
        case .number(let value): value
        default: nil
        }
    }
}
