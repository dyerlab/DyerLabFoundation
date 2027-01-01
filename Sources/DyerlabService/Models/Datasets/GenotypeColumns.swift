//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeColumns.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PopulationGenetics

/// The columns of a genotype CSV, where their names don't say what they are.
public struct GenotypeColumns: Sendable, Equatable {
    /// The strata, outermost first and the population last.
    public var strata: [String]?
    /// Each individual's id, or each family's in parent–offspring data.
    public var id: String?
    /// The offspring's number, 0 for the mother, in parent–offspring data.
    public var offspring: String?
    /// The latitude.
    public var latitude: String?
    /// The longitude.
    public var longitude: String?
    /// The loci.
    public var loci: [String]?

    /// Whether no column is named.
    public var isEmpty: Bool { self == GenotypeColumns() }

    /// Creates a set of columns; any left out are detected from the header.
    ///
    /// - Parameters:
    ///   - strata: The strata, outermost first and the population last.
    ///   - id: Each individual's id, or each family's in parent–offspring data.
    ///   - offspring: The offspring's number, 0 for the mother.
    ///   - latitude: The latitude.
    ///   - longitude: The longitude.
    ///   - loci: The loci.
    public init(strata: [String]? = nil, id: String? = nil, offspring: String? = nil, latitude: String? = nil,
                longitude: String? = nil, loci: [String]? = nil) {
        self.strata = strata
        self.id = id
        self.offspring = offspring
        self.latitude = latitude
        self.longitude = longitude
        self.loci = loci
    }

    /// Applies the named columns to what was detected.
    ///
    /// - Parameter layout: The detected layout.
    /// - Returns: The layout to import with.
    func applied(to layout: GenotypeTableLayout) -> GenotypeTableLayout {
        let named = Set((strata ?? []) + [id, offspring, latitude, longitude].compactMap(\.self))
        return GenotypeTableLayout(
            partitionColumns: strata ?? layout.partitionColumns.filter { !named.contains($0) },
            idColumn: id ?? layout.idColumn, offspringColumn: offspring ?? layout.offspringColumn,
            latitudeColumn: latitude ?? layout.latitudeColumn, longitudeColumn: longitude ?? layout.longitudeColumn,
            locusColumns: loci ?? layout.locusColumns.filter { !named.contains($0) },
            unassignedColumns: layout.unassignedColumns.filter { !named.contains($0) && !(loci ?? []).contains($0) })
    }
}
