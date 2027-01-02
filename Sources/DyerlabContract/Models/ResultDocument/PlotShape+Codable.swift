//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotShape+Codable.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The JSON of a shape: its name, count, mean, five `quartiles` from the lowest value to the highest, and the density
/// at each of its `places`.
extension PlotShape: Codable {

    /// The names of the JSON fields, which are part of the file format.
    private enum Key: String, CodingKey { case name, count, mean, quartiles, places, densities }

    /// Reads a shape.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` if a field is missing, or the lists have the wrong lengths.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        let quartiles = try container.decode([Double].self, forKey: .quartiles)
        let places = try container.decode([Double].self, forKey: .places)
        let densities = try container.decode([Double].self, forKey: .densities)
        guard quartiles.count == 5, places.count == densities.count else {
            throw DecodingError.dataCorruptedError(forKey: .quartiles, in: container,
                                                   debugDescription: "The shape’s lists have the wrong lengths.")
        }
        self.init(name: try container.decode(String.self, forKey: .name),
                  count: try container.decode(Int.self, forKey: .count),
                  mean: try container.decode(Double.self, forKey: .mean),
                  quartiles: quartiles, places: places, densities: densities)
    }

    /// Writes the shape.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An `EncodingError` if a value can't be written.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        try container.encode(name, forKey: .name)
        try container.encode(count, forKey: .count)
        try container.encode(mean, forKey: .mean)
        try container.encode([lowest, lowerQuartile, median, upperQuartile, highest], forKey: .quartiles)
        try container.encode(places, forKey: .places)
        try container.encode(densities, forKey: .densities)
    }
}
