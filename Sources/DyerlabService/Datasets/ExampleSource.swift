//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExampleSource.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Graph
import PopulationGenetics
import PresentationZen

/// The datasets that come with the package.
public enum ExampleSource: String, CaseIterable, Sendable {
    /// Microsatellites of *Araptus attenuatus*, a bark beetle, in populations with coordinates.
    case arapat
    /// Microsatellites of *Cornus florida*, flowering dogwood, in maternal families.
    case cornus
    /// A panel of SNPs.
    case phylog
    /// The population graph of *Lophocereus schottii*, a cactus.
    case lopho

    /// What it is.
    public var summary: String {
        switch self {
        case .arapat: "Genotypes of the bark beetle Araptus attenuatus in populations with coordinates"
        case .cornus: "Genotypes of flowering dogwood (Cornus florida) mothers and offspring"
        case .phylog: "A panel of SNP genotypes"
        case .lopho: "The population graph of the cactus Lophocereus schottii, with coordinates"
        }
    }

    /// Reads it.
    ///
    /// - Returns: The dataset.
    /// - Throws: An import error if a bundled file is missing.
    public func load() throws -> LoadedDataset {
        let content: any CapabilityDataset = switch self {
        case .arapat: try ExampleDataset.arapatPopulations.load()
        case .cornus: try ExampleDataset.cornusFamilies.load()
        case .phylog: try ExampleDataset.phylogSNPPanel.load()
        case .lopho:
            GraphSnapshot(try Graph.importGeoJSON(contentsOf: GraphExampleData.url("lopho", extension: "geojson")))
        }
        return LoadedDataset(name: rawValue, content: content)
    }
}
