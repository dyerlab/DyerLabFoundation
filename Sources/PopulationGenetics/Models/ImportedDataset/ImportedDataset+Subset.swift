//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Subset.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension ImportedDataset {

    /// The dataset with only some individuals, keeping their families, strata and allele coding.
    ///
    /// - Parameter rows: Their positions in `matrix`, each once.
    /// - Returns: The smaller dataset; a family with neither its mother nor any offspring left is dropped.
    func subset(individuals rows: [Int]) -> ImportedDataset {
        let position = Dictionary(uniqueKeysWithValues: rows.enumerated().map { ($1, $0) })
        let families = parentage.families.compactMap { family -> MaternalFamily? in
            let mother = family.mother.flatMap { position[$0] }
            let offspring = family.offspring.compactMap { position[$0] }
            guard mother != nil || !offspring.isEmpty else { return nil }
            return MaternalFamily(id: family.id, mother: mother, offspring: offspring)
        }
        let ids = Set(rows.map { matrix.individuals[$0].id })
        return ImportedDataset(matrix: matrix.subset(individuals: rows), parentage: ParentageDesign(families: families),
                               strata: strata.filter { ids.contains($0.key) }, attributes: attributes)
    }

    /// The dataset with only some populations: their adults, and those adults' offspring.
    ///
    /// - Parameter populations: The populations to keep.
    /// - Returns: The smaller dataset, with individuals in their original order.
    func subset(populations: [DiversityPlotOptions.Group]) -> ImportedDataset {
        subset(adults: Set(populations.flatMap(\.ordinals)))
    }

    /// The dataset with only some adults, and their offspring.
    ///
    /// - Parameter adults: The adults' positions in `matrix`.
    /// - Returns: The smaller dataset, with individuals in their original order.
    func subset(adults: Set<Int>) -> ImportedDataset {
        let offspring = parentage.families.filter { $0.mother.map(adults.contains) ?? false }.flatMap(\.offspring)
        return subset(individuals: adults.union(offspring).sorted())
    }

    /// The dataset with only some loci.
    ///
    /// - Parameter indices: Their positions in `matrix.loci`, in the order wanted.
    /// - Returns: The dataset, with every individual.
    func subset(loci indices: [Int]) -> ImportedDataset {
        ImportedDataset(matrix: GenotypeMatrix(individuals: matrix.individuals, loci: indices.map { matrix.loci[$0] },
                                               columns: indices.map { matrix.columns[$0] }),
                        parentage: parentage, strata: strata, attributes: attributes)
    }
}
