//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FigureColumn+Codable.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A column as JSON: its `name`, `role`, `kind` (`number`, `text` or `date`) and `values`.
///
/// Missing values and NaN are `null`. JSON has no infinity, so it is the text `Infinity` or `-Infinity`, which R's
/// `as.numeric()` reads.
extension FigureColumn: Codable {

    /// The names of the JSON fields, which are part of the file format.
    private enum Key: String, CodingKey { case name, role, kind, values }

    /// Reads a column.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` for an unknown kind or unreadable values.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        let kind = try container.decode(String.self, forKey: .kind)
        let role = try container.decodeIfPresent(String.self, forKey: .role).flatMap(DataColumnRole.init(rawValue:))
        self.init(name: try container.decode(String.self, forKey: .name), role: role,
                  values: try Values(from: container.superDecoder(forKey: .values), kind: kind))
    }

    /// Writes the column.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An `EncodingError` if a value can't be written.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(role?.rawValue, forKey: .role)
        try container.encode(values.kindName, forKey: .kind)
        try values.encode(to: container.superEncoder(forKey: .values))
    }
}

extension FigureColumn.Values {

    /// The kind of value, as it is stored.
    package var kindName: String {
        switch self {
        case .numbers: "number"
        case .text: "text"
        case .dates: "date"
        }
    }

    /// Reads a list of values of a known kind.
    ///
    /// - Parameters:
    ///   - decoder: Where to read the list from.
    ///   - kind: The kind, as in ``kindName``.
    /// - Throws: `DecodingError` if the kind is unknown or a value isn't of it.
    package init(from decoder: any Decoder, kind: String) throws {
        var list = try decoder.unkeyedContainer()
        switch kind {
        case "number":
            var numbers: [Double?] = []
            numbers.reserveCapacity(list.count ?? 0)
            while !list.isAtEnd {
                if try list.decodeNil() {
                    numbers.append(nil)
                } else if let number = try? list.decode(Double.self) {
                    numbers.append(number)
                } else {
                    let text = try list.decode(String.self)
                    guard let number = Double(text) else {
                        throw DecodingError.dataCorruptedError(in: list, debugDescription: "“\(text)” isn’t a number.")
                    }
                    numbers.append(number)
                }
            }
            self = .numbers(numbers)
        case "text":
            var texts: [String?] = []
            while !list.isAtEnd { texts.append(try list.decodeNil() ? nil : try list.decode(String.self)) }
            self = .text(texts)
        case "date":
            var dates: [Date?] = []
            while !list.isAtEnd {
                dates.append(try list.decodeNil() ? nil : try Date(list.decode(String.self), strategy: .iso8601))
            }
            self = .dates(dates)
        default:
            throw DecodingError.dataCorruptedError(in: list, debugDescription: "“\(kind)” isn’t a kind of column.")
        }
    }

    /// Writes the values as a plain list.
    ///
    /// - Parameter encoder: Where to write the list.
    /// - Throws: Any error from the encoder.
    package func encode(to encoder: any Encoder) throws {
        var list = encoder.unkeyedContainer()
        switch self {
        case .numbers(let numbers):
            for number in numbers {
                if let number, !number.isNaN {
                    if number.isInfinite {
                        try list.encode(number > 0 ? "Infinity" : "-Infinity")
                    } else {
                        try list.encode(number)
                    }
                } else {
                    try list.encodeNil()
                }
            }
        case .text(let texts):
            for text in texts { if let text { try list.encode(text) } else { try list.encodeNil() } }
        case .dates(let dates):
            for date in dates { if let date { try list.encode(date.ISO8601Format()) } else { try list.encodeNil() } }
        }
    }
}
