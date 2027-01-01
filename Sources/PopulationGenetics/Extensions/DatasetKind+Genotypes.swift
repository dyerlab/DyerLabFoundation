//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DatasetKind+Genotypes.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

public extension DatasetKind {
    /// Diploid genotypes of individuals, usually sampled in populations.
    static let genotypes = DatasetKind(rawValue: "genotypes")
}

public extension DatasetFact {
    /// Individuals of any age.
    static let individuals = DatasetFact(rawValue: "individuals")
    /// Adults: everyone but the offspring of parent–offspring data.
    static let adults = DatasetFact(rawValue: "adults")
    /// Loci.
    static let loci = DatasetFact(rawValue: "loci")
    /// Loci whose position on a contig is known.
    static let locatedLoci = DatasetFact(rawValue: "located_loci")
    /// The contigs, such as chromosomes or scaffolds, that loci are on.
    static let contigs = DatasetFact(rawValue: "contigs")
    /// Populations, the innermost strata.
    static let populations = DatasetFact(rawValue: "populations")
    /// Populations with enough adults for a population graph.
    static let graphPopulations = DatasetFact(rawValue: "populations_of_3_or_more_adults")
    /// Populations with coordinates.
    static let locatedPopulations = DatasetFact(rawValue: "located_populations")
    /// Levels the populations are grouped into, outermost first, ending with the populations themselves.
    static let strataLevels = DatasetFact(rawValue: "strata_levels")
    /// Numbers the populations were decorated with, such as an elevation.
    static let populationNumbers = DatasetFact(rawValue: "population_numbers")
    /// Ways the populations are grouped: the larger strata, and text they were decorated with, such as a watershed.
    static let populationGroupings = DatasetFact(rawValue: "population_groupings")
    /// The groups of every grouping.
    static let populationGroups = DatasetFact(rawValue: "population_groups")
    /// Maternal families with offspring.
    static let families = DatasetFact(rawValue: "families")
}
