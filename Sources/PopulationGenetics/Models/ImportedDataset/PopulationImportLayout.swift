//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationImportLayout.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Column-role configuration for importing a population/strata genotype table
/// (adult individuals grouped into a hierarchy of strata, no parentage — as
/// opposed to `GenotypeImportLayout`'s family/offspring shape).
public struct PopulationImportLayout: Sendable {

    /// Header(s) of the hierarchical stratum columns, ordered outer to inner
    /// (e.g. `["Species", "Cluster", "Population"]`). Every individual is
    /// tagged with one `StratumReference` per configured level.
    public var strataColumns: [String]

    /// Optional individual-name column; if `nil`, names are synthesized as `row_<n>`.
    public var nameColumn: String?

    /// Optional latitude / longitude columns (parsed as `Double`) for spatial work.
    public var latitudeColumn: String?
    /// Optional longitude column name (paired with `latitudeColumn`).
    public var longitudeColumn: String?

    /// Explicit locus columns, in order. If `nil`, every column that is not a
    /// metadata column (strata/name/lat/lon) is treated as a locus.
    public var locusColumns: [String]?

    /// Allele separator within a genotype cell.
    public var alleleSeparator: Character

    /// Creates a layout configuration, all parameters optional with sensible defaults.
    ///
    /// - Parameters:
    ///   - strataColumns: Stratum column headers, outer to inner (default `["Population"]`).
    ///   - nameColumn: Individual-name column, or `nil` to synthesize names.
    ///   - latitudeColumn: Latitude column, if any.
    ///   - longitudeColumn: Longitude column, if any.
    ///   - locusColumns: Explicit locus columns, or `nil` to use every non-metadata column.
    ///   - alleleSeparator: The character between the two alleles of a genotype (default `":"`).
    public init(
        strataColumns: [String] = ["Population"],
        nameColumn: String? = nil,
        latitudeColumn: String? = nil,
        longitudeColumn: String? = nil,
        locusColumns: [String]? = nil,
        alleleSeparator: Character = ":"
    ) {
        self.strataColumns = strataColumns
        self.nameColumn = nameColumn
        self.latitudeColumn = latitudeColumn
        self.longitudeColumn = longitudeColumn
        self.locusColumns = locusColumns
        self.alleleSeparator = alleleSeparator
    }
}
