//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierCapability.swift
//  PopulationGenetics
//
//  REDO FROM FIRST PRINCIPLES. This is a stub: it finds nothing.
//
//  The code that was here was written after reading the source of FDIST2, LOSITAN, OutFLANK and qvalue, so it was
//  removed. Write it again from the published methods and this package's own tools, without reading or copying any
//  program's source. Check it by simulation: its false positive rate should be the nominal one.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// The place of a test for outlier loci, which isn't implemented.
///
/// It does no analysis, and the catalog doesn't list it. List it there once it has a method.
public enum OutlierCapability: Capability {

    /// What it will be. It has no options yet.
    public static let description = CapabilityDescription(
        id: "outlier_loci", title: "Outlier loci", summary: "Not available: no test for outlier loci is implemented.",
        example: "Find the outlier loci", accepts: .genotypes, requirements: [DataRequirement(2, .loci)],
        parameters: [])

    /// Refuses the request.
    ///
    /// - Parameters:
    ///   - input: The genotypes, which aren't used.
    ///   - arguments: The options, which aren't used.
    ///   - context: The dataset's name, which isn't used.
    /// - Returns: Nothing, as it always throws.
    /// - Throws: A `RequestProblem` that says the analysis isn't available.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        throw RequestProblem("Tests for outlier loci aren’t available.")
    }
}
