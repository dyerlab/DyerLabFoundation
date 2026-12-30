//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphDiagnostics+Checks.swift
//  PopulationGenetics
//
//  The checks behind PopulationGraphDiagnostics, with their thresholds and advice.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

extension PopulationGraphDiagnostics {

    /// Judges the design and the graph.
    ///
    /// - Parameters:
    ///   - gamma: The bandwidth multiplier, for the degree share's name.
    ///   - minimumHeterozygotes: The expected heterozygotes a stratum needs.
    /// - Returns: The checks, section by section.
    func makeChecks(gamma: Double, minimumHeterozygotes: Double) -> [DiagnosticCheck] {
        func format(_ value: Double, _ digits: Int) -> String { String(format: "%.\(digits)f", value) }
        func status(_ isBad: Bool) -> DiagnosticCheck.Status { isBad ? .warn : .ok }
        let K = strata.count, largest = componentSizes.first ?? 0, components = componentSizes.count
        let sizes = strata.map { Double($0.sampleSize) }
        let expected = strata.map(\.medianHeterozygotes).filter { !$0.isNaN }
        let thin = expected.count { $0 < minimumHeterozygotes }

        var checks = [
            DiagnosticCheck(.design, "Strata in the largest component",
                            value: components > 1 ? "\(largest) of \(K)" : "\(largest)", threshold: "≥ 15",
                            status: status(largest < 15),
                            note: largest < 10 ? "Too few to certify direction; report signs as descriptions."
                                : largest < 15 ? "The source–sink test has low power; calibrate ΔR² with the symmetric "
                                    + "null." : nil),
            DiagnosticCheck(.design, "Individuals per stratum",
                            value: String(format: "%.0f–%.0f (median %g)", sizes.min() ?? 0, sizes.max() ?? 0,
                                          empiricalQuantile(sizes, probability: 0.5))),
            DiagnosticCheck(.design, "Polymorphic loci", value: "\(polymorphicLoci) of \(locusCount)",
                            threshold: "≥ 10", status: status(polymorphicLoci < 10),
                            note: polymorphicLoci < 10
                                ? "The rule ΔR² > 0 is liberal; calibrate it with the symmetric null." : nil),
            DiagnosticCheck(.design, "Alleles per locus", value: String(format: "median %g", medianAlleles)),
            DiagnosticCheck(.design, "Gst and mean Hs", value: "\(format(gst, 3)) and \(format(hs, 3))"),
            DiagnosticCheck(.design, "Expected heterozygotes per locus",
                            value: "median \(format(empiricalQuantile(expected, probability: 0.5), 1)) "
                                + "(minimum \(format(expected.min() ?? .nan, 1)))",
                            threshold: String(format: "≥ %g", minimumHeterozygotes), status: status(thin > 0),
                            note: thin > 0 ? "\(thin) of \(K) strata fall below; their within-stratum variance is "
                                + "poorly estimated." : nil),
        ]
        if let design {
            checks.append(DiagnosticCheck(.estimate, "Rotated variables",
                                          value: "\(design.variables) on \(design.degreesOfFreedomWithin) df",
                                          note: "\(design.constantWithin) dropped; \(design.rankBetween) "
                                              + "discriminant axes."))
        }
        checks += [
            DiagnosticCheck(.graph, "Components", value: "\(components) (largest \(largest))", threshold: "1",
                            status: status(components > 1),
                            note: components > 1 ? "Test within a component." : nil),
            DiagnosticCheck(.graph, "Mean degree and leaves", value: "\(format(meanDegree, 1)) and \(leaves)"),
            DiagnosticCheck(.graph, String(format: "Degree share (γ = %g)", gamma), value: format(degreeShare, 2),
                            threshold: "≤ 0.15", status: degreeShare.isNaN ? nil : status(degreeShare > 0.15),
                            note: degreeShare > 0.15 ? "The source–sink score is partly set by node degree." : nil),
            DiagnosticCheck(.graph, "Correlation of S with its degree-only value",
                            value: format(degreeScoreCorrelation, 2)),
        ]
        if let optimalAllocation {
            checks.append(DiagnosticCheck(.reference, "Optimal allocation for Φ",
                                          value: "\(optimalAllocation.strata) strata of "
                                              + "\(optimalAllocation.perStratum)",
                                          note: "Generally too thin for a graph."))
        }
        return checks
    }
}
