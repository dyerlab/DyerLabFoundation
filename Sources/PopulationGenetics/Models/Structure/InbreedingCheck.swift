//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  InbreedingCheck.swift
//  PopulationGenetics
//
//  Whether genotypes depart from random mating within populations. An AMOVA of
//  gene copies has no level for individuals, so it can't say, and its Φ_ST is
//  moved by it: an individual's two copies are taken to be independent, though
//  permutations keep them together.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Weir & Cockerham's F_IS over all loci, with its standard error from leaving out one locus at a time.
struct InbreedingCheck: Sendable, Equatable {

    /// The smallest F_IS, either way, that is worth pointing out.
    static let threshold = 0.05
    /// The fewest loci that give a standard error to go by.
    static let fewestLoci = 5

    /// F_IS.
    let value: Double
    /// Its standard error.
    let standardError: Double

    /// Estimates F_IS.
    ///
    /// - Parameter loci: Each locus's components.
    /// - Returns: `nil` with too few loci, or where F_IS can't be estimated.
    init?(_ loci: [LocusComponents?]) {
        let parts = loci.compactMap { $0?.weirCockerham?.sigma }.filter { $0[1] + $0[2] > 0 }
        guard parts.count >= Self.fewestLoci else { return nil }
        let above = parts.reduce(0) { $0 + $1[1] }, below = parts.reduce(0) { $0 + $1[1] + $1[2] }
        guard below > 0 else { return nil }
        let without = parts.map { (above - $0[1]) / (below - $0[1] - $0[2]) }, count = Double(parts.count)
        let mean = without.reduce(0, +) / count
        value = above / below
        standardError = ((count - 1) / count * without.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }).squareRoot()
        guard standardError.isFinite else { return nil }
    }

    /// Whether it is large enough to look at, and more than two standard errors from 0.
    var isNotable: Bool { abs(value) >= Self.threshold && abs(value) > 2 * standardError }

    /// A remark for whoever estimated differentiation.
    ///
    /// - Parameters:
    ///   - statistic: The statistic estimated. F_IS moves both kinds of Φ_ST, and not θ.
    ///   - theta: Weir & Cockerham's θ, if it can be estimated.
    /// - Returns: What was found and where to look.
    func remark(on statistic: StructureSpec.Statistic, theta: Double?) -> String {
        let number = AnalysisReport.number
        var text = "F_IS is \(number(value)) (standard error \(number(standardError)), over loci): there are "
            + "\(value < 0 ? "more" : "fewer") heterozygotes within populations than random mating would give. Look at "
            + "Fis by population and across loci."
        guard let theta else { return text }
        switch statistic {
        case .phiGenotypes:
            // Among populations the variance is 2θ, and within them (1 − θ)(1 + F_IS).
            text += " This Φ_ST has no level within individuals, so F_IS \(value < 0 ? "raises" : "lowers") it. θ, "
                + "which allows for it, is \(number(theta))."
        case .phiGeneCopies:
            text += " This Φ_ST takes the two gene copies in an individual to be independent, so F_IS moves it a "
                + "little; θ, which allows for it, is \(number(theta))."
        case .theta, .phiGametes: break
        }
        return text
    }
}
