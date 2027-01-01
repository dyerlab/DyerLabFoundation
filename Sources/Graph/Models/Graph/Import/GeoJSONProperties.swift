//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeoJSONProperties.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI

/// A feature's freeform `properties` object, decoded generically so any
/// property name/type combination the source data happens to carry survives
/// the round trip (beyond the handful of well-known keys `importGeoJSON` reads directly).
struct GeoJSONProperties: Decodable {
    /// The values by name.
    var values: [String: GeoJSONScalar]

    /// Reads every property, whatever its name.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` if a value is a list or an object.
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        values = try container.decode([String: GeoJSONScalar].self)
    }

    /// A property that is text.
    ///
    /// - Parameter key: The property's name.
    /// - Returns: The text, or `nil` if there is no such property or it isn't text.
    func stringValue(_ key: String) -> String? {
        if case .string(let s)? = values[key] { return s }
        return nil
    }

    /// A property that is a number.
    ///
    /// - Parameter key: The property's name.
    /// - Returns: The number, or `nil` if there is no such property or it isn't a number.
    func numberValue(_ key: String) -> Double? {
        if case .number(let d)? = values[key] { return d }
        return nil
    }

    /// Takes out a property that should be text, whatever it holds.
    ///
    /// - Parameter key: The property's name.
    /// - Returns: The text, or `nil` if there was no such property or it wasn't text.
    mutating func removeString(_ key: String) -> String? {
        defer { values.removeValue(forKey: key) }
        return stringValue(key)
    }

    /// Takes out a property that should be a number, whatever it holds.
    ///
    /// - Parameter key: The property's name.
    /// - Returns: The number, or `nil` if there was no such property or it wasn't a number.
    mutating func removeNumber(_ key: String) -> Double? {
        defer { values.removeValue(forKey: key) }
        return numberValue(key)
    }
}
