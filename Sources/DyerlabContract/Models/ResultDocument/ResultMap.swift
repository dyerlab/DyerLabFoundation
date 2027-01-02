//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultMap.swift
//  DyerlabContract
//
//  Places on a map, sized by a number, with lines between them.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Places on a map, optionally sized by a number and joined by lines.
public struct ResultMap: Equatable, Sendable {

    /// One place.
    public struct Place: Equatable, Sendable {
        /// Its name.
        public var name: String
        /// Its latitude, in decimal degrees.
        public var latitude: Double
        /// Its longitude, in decimal degrees.
        public var longitude: Double
        /// The number its circle shows, or `nil` if it has none.
        public var size: Double?

        /// Creates a place.
        ///
        /// - Parameters:
        ///   - name: Its name.
        ///   - latitude: Its latitude, in decimal degrees.
        ///   - longitude: Its longitude, in decimal degrees.
        ///   - size: The number its circle shows; one that isn't finite counts as missing (default none).
        public init(_ name: String, latitude: Double, longitude: Double, size: Double? = nil) {
            self.name = name
            self.latitude = latitude
            self.longitude = longitude
            self.size = size.flatMap { $0.isFinite ? $0 : nil }
        }
    }

    /// A line between two places.
    public struct Edge: Equatable, Sendable {
        /// The name of the place at one end.
        public var from: String
        /// The name of the place at the other.
        public var to: String

        /// Creates a line.
        ///
        /// - Parameters:
        ///   - from: The name of the place at one end.
        ///   - to: The name of the place at the other.
        public init(from: String, to: String) {
            self.from = from
            self.to = to
        }
    }

    /// The places.
    public var places: [Place]
    /// The lines between them.
    public var edges: [Edge]
    /// What the circles' sizes show, or `nil` if they are all alike.
    public var sizeName: String?
    /// What the map shows.
    public var caption: String

    /// The places as a table: `place`, `latitude`, `longitude` and the number shown by size.
    public var table: ResultTable {
        var columns = [FigureColumn(name: "place", values: .text(places.map(\.name))),
                       FigureColumn(name: "latitude", values: .numbers(places.map(\.latitude))),
                       FigureColumn(name: "longitude", values: .numbers(places.map(\.longitude)))]
        if let sizeName { columns.append(FigureColumn(name: sizeName, values: .numbers(places.map(\.size)))) }
        return ResultTable(columns, caption: caption)
    }

    /// Creates a map.
    ///
    /// - Parameters:
    ///   - places: The places.
    ///   - edges: The lines between them (default none).
    ///   - sizeName: What the circles' sizes show (default nothing: they are all alike).
    ///   - caption: What the map shows (default nothing).
    public init(_ places: [Place], edges: [Edge] = [], sizeName: String? = nil, caption: String = "") {
        self.places = places
        self.edges = edges
        self.sizeName = sizeName
        self.caption = caption
    }

    /// Creates a map from its table.
    ///
    /// - Parameters:
    ///   - table: The places, with the columns ``table`` has.
    ///   - edges: The lines between them.
    ///   - sizeName: The column shown by size, if there is one.
    /// - Returns: `nil` if the table has no names or coordinates.
    init?(_ table: ResultTable, edges: [Edge], sizeName: String?) {
        func numbers(_ name: String) -> [Double?]? {
            guard case .numbers(let values)? = table.columns.last(where: { $0.name == name })?.values else {
                return nil
            }
            return values
        }
        guard case .text(let names)? = table.columns.first?.values,
              let latitudes = numbers("latitude"), let longitudes = numbers("longitude"),
              Set([names.count, latitudes.count, longitudes.count]).count == 1
        else { return nil }
        let sizes = sizeName.flatMap(numbers)
        self.init(names.indices.compactMap { index in
            guard let latitude = latitudes[index], let longitude = longitudes[index] else { return nil }
            return Place(names[index] ?? "", latitude: latitude, longitude: longitude,
                         size: sizes.flatMap { $0.indices.contains(index) ? $0[index] : nil })
        }, edges: edges, sizeName: sizeName, caption: table.caption)
    }
}
