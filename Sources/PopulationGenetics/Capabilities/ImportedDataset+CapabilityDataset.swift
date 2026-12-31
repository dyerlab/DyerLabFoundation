//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+CapabilityDataset.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension ImportedDataset: CapabilityDataset {
    /// Genotypes.
    public static var kind: DatasetKind { .genotypes }

    /// How many individuals, loci, populations and families it has, and the names of the loci, populations,
    /// strata levels, and what the populations can be chosen by.
    public var profile: DatasetProfile {
        let options = DiversityPlotOptions(dataset: self)
        let levels = StructureOptions(dataset: self, sample: .adults).levels
        var names: [DatasetFact: [String]] = [
            .loci: options.loci, .populations: options.populations.map(\.name), .strataLevels: levels,
        ]
        let numbers = Set(attributes.values.flatMap(\.numbers.keys)).sorted(), groupings = populationGroupings
        if !numbers.isEmpty { names[.populationNumbers] = numbers }
        let contigs = LocusValues.contigs(of: matrix.loci)
        if !contigs.isEmpty { names[.contigs] = contigs }
        if !groupings.isEmpty {
            names[.populationGroupings] = groupings
            var seen: Set<String> = []
            names[.populationGroups] = groupings.flatMap(populationGroups(in:)).filter { seen.insert($0).inserted }
        }
        return DatasetProfile(kind: .genotypes, counts: [
            .individuals: matrix.individualCount, .adults: adultOrdinals.count, .loci: matrix.locusCount,
            .locatedLoci: matrix.loci.count { $0.location > 0 },
            .populations: options.populations.count,
            .graphPopulations: options.populations.count {
                $0.ordinals.count >= PopulationGraphBuilder.minimumPopulationSize
            },
            .locatedPopulations: PopulationGraphBuilder.centroids(in: self).count, .strataLevels: levels.count,
            .families: options.families.count, .populationGroupings: groupings.count,
        ], names: names)
    }
}
