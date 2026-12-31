//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StoredDataset.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

/// One of the datasets a project file holds, without its data.
///
/// A file starts with what was imported. A filter or an estimated graph adds another, which says how it was made.
public struct StoredDataset: Codable, Equatable, Sendable, Identifiable {

    /// Where a dataset's data is. Open, so that a file from a later version can still be read.
    public struct Source: RawRepresentable, Codable, Hashable, Sendable {
        /// The source's name in the file.
        public let rawValue: String

        /// Creates a source.
        ///
        /// - Parameter rawValue: Its name in the file.
        public init(rawValue: String) { self.rawValue = rawValue }

        /// The file's genotypes.
        public static let genotypes = Source(rawValue: "genotypes")
        /// The file's population graph.
        public static let graph = Source(rawValue: "graph")
        /// The matrix with the dataset's name.
        public static let matrix = Source(rawValue: "matrix")
        /// Columns stored with the dataset. See ``ProjectStore/datasetParts(of:)``.
        public static let columns = Source(rawValue: "columns")
        /// Nowhere: its ``StoredDataset/provenance`` makes it again.
        public static let recipe = Source(rawValue: "recipe")
    }

    /// Its id, such as `d1`, unique in the file.
    public var id: String
    /// Its name.
    public var name: String
    /// The kind of data.
    public var kind: DatasetKind
    /// How many there are of each thing.
    public var counts: [DatasetFact: Int]
    /// Where its data is.
    public var source: Source
    /// The request that made it, or `nil` if it was imported.
    public var provenance: Provenance?
    /// When it was made.
    public var createdAt: Date

    /// Creates a dataset's entry.
    ///
    /// - Parameters:
    ///   - id: Its id.
    ///   - name: Its name.
    ///   - kind: The kind of data.
    ///   - counts: How many there are of each thing.
    ///   - source: Where its data is.
    ///   - provenance: The request that made it (default `nil`, it was imported).
    ///   - createdAt: When it was made (default now).
    public init(id: String, name: String, kind: DatasetKind, counts: [DatasetFact: Int], source: Source,
                provenance: Provenance? = nil, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.kind = kind
        self.counts = counts
        self.source = source
        self.provenance = provenance
        self.createdAt = createdAt
    }
}
