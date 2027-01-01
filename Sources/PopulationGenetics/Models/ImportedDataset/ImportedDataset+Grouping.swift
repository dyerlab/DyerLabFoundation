//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Grouping.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The ways a dataset's individuals are grouped.
extension ImportedDataset {

    /// The larger strata, outermost first, then the text the populations were decorated with.
    public var populationGroupings: [String] {
        let levels = StructureOptions(dataset: self, sample: .adults).levels.dropLast()
        return levels + Set(attributes.values.flatMap(\.text.keys)).subtracting(levels).sorted()
    }

    /// The groups in a grouping.
    ///
    /// - Parameter grouping: One of ``populationGroupings``.
    /// - Returns: Their names, in order.
    public func populationGroups(in grouping: String) -> [String] {
        Set(adultOrdinals.compactMap { group(ofIndividualAt: $0, in: grouping) }).sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        }
    }

    /// The group an individual is in: its own stratum, or what its population was decorated with.
    ///
    /// - Parameters:
    ///   - ordinal: The individual's position in ``matrix``.
    ///   - grouping: One of ``populationGroupings``.
    /// - Returns: The group's name, or `nil` if it isn't known.
    func group(ofIndividualAt ordinal: Int, in grouping: String) -> String? {
        let lineage = strata[matrix.individuals[ordinal].id] ?? []
        return lineage.first { $0.level == grouping }?.name
            ?? lineage.last.flatMap { attributes[$0.name]?.text[grouping] }
    }
}
