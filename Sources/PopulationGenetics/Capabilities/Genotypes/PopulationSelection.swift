//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationSelection.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Writes up a dataset made by choosing populations.
enum PopulationSelection {

    /// Makes the dataset.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - kept: The populations to keep.
    ///   - all: Every population.
    ///   - name: The new dataset's name.
    ///   - notes: Remarks (default none).
    /// - Returns: The new dataset and what it holds.
    /// - Throws: A `RequestProblem` if `kept` is empty or everything.
    static func output(_ input: ImportedDataset, keeping kept: [DiversityPlotOptions.Group],
                       of all: [DiversityPlotOptions.Group], name: String, notes: [ResultNote] = []) throws
        -> CapabilityOutput {
        guard !kept.isEmpty else { throw RequestProblem("No population would be left, so no dataset was made.") }
        guard kept.count < all.count else {
            throw RequestProblem("All \(all.count.reportText) populations would be kept, so no dataset was made.")
        }
        let adults = kept.reduce(0) { $0 + $1.ordinals.count }
        return CapabilityOutput(ResultDocument("New dataset", [
            .text("\(kept.count.reportText) of \(all.count.reportText) populations and "
                  + "\(adults.reportText) adults kept: " + kept.map(\.name).joined(separator: ", ") + "."),
        ], notes: notes), dataset: DerivedDataset(name: name, content: input.subset(populations: kept)))
    }
}
