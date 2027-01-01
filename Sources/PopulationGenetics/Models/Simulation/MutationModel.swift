//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MutationModel.swift
//  PopulationGenetics
//
//  How alleles mutate in a simulation, a port of gstudio's mutation_model().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The rate and kind of mutation in a ``PopulationSimulation``.
public struct MutationModel: Sendable, Hashable {

    /// What a mutation produces.
    public enum Process: Sendable, Hashable {

        /// An allele not seen before: one more than the largest numeric allele present, or a new label `iam_1`,
        /// `iam_2`, ... for alleles that aren't numbers.
        case infiniteAlleles

        /// Any other of alleles 1 to `states`, equally often. Alleles that aren't numbers don't mutate.
        case finiteAlleles(states: Int)

        /// One repeat more or less, never below 1. Alleles that aren't numbers don't mutate.
        case stepwise
    }

    /// The chance that an allele copy mutates in a generation.
    public let rate: Double

    /// What a mutation produces.
    public let process: Process

    /// Creates a model.
    ///
    /// - Parameters:
    ///   - rate: The chance that an allele copy mutates in a generation.
    ///   - process: What a mutation produces.
    /// - Returns: `nil` if the rate isn't between 0 and 1, or there are fewer than two states.
    public init?(rate: Double, process: Process) {
        guard rate >= 0, rate <= 1 else { return nil }
        if case .finiteAlleles(let states) = process, states < 2 { return nil }
        self.rate = rate
        self.process = process
    }

    /// What an allele becomes.
    ///
    /// - Parameters:
    ///   - allele: The allele's label.
    ///   - largest: The largest numeric allele at the locus.
    ///   - labels: Every label already used at the locus.
    ///   - rng: The generator.
    /// - Returns: The new label, padded with zeros to the old one's width, or `nil` if it doesn't mutate.
    func mutate(_ allele: String, largest: Double, labels: [String], using rng: inout RMersenneTwister) -> String? {
        let number = Double(allele)
        let value: Int
        switch (process, number) {
        case (.infiniteAlleles, nil):
            // gstudio restarts its count every generation, which can repeat a label; this never does.
            var index = 1
            while labels.contains("iam_\(index)") { index += 1 }
            return "iam_\(index)"
        case (.infiniteAlleles, _?):
            value = Int(largest) + 1
        case (.finiteAlleles(let states), let number?):
            let others = (1...states).filter { Double($0) != number }
            value = others[rng.unifIndex(others.count)]
        case (.stepwise, let number?):
            value = max(Int(number) + (rng.unifIndex(2) == 0 ? -1 : 1), 1)
        case (_, nil):
            return nil
        }
        let digits = String(value)
        return String(repeating: "0", count: max(0, allele.count - digits.count)) + digits
    }
}
