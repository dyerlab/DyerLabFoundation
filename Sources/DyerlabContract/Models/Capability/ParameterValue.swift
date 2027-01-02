//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterValue.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A checked option of a request.
public enum ParameterValue: Codable, Hashable, Sendable {
    /// One name or choice.
    case text(String)
    /// Several names or choices.
    case list([String])
    /// A whole number.
    case integer(Int)
    /// Any number.
    case number(Double)
    /// Yes or no.
    case flag(Bool)

    /// The value as it reads in a request line.
    public var description: String {
        switch self {
        case .text(let value): value
        case .list(let values): values.joined(separator: ", ")
        case .integer(let value): String(value)
        case .number(let value): value == value.rounded() && abs(value) < 1e15 ? String(Int(value)) : String(value)
        case .flag(let value): value ? "yes" : "no"
        }
    }

    /// The value as JSON.
    public var json: JSONValue {
        switch self {
        case .text(let value): .string(value)
        case .list(let values): .array(values.map(JSONValue.string))
        case .integer(let value): .integer(value)
        case .number(let value): .number(value)
        case .flag(let value): .bool(value)
        }
    }
}
