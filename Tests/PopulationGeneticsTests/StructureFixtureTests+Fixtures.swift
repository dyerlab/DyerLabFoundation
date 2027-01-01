//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StructureFixtureTests+Fixtures.swift
//  PopulationGeneticsTests
//
//  What the tests read from R’s fixtures, and the helpers that compare with it.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import Matrix
@testable import PopulationGenetics

extension StructureFixtureTests {

    /// A two-level AMOVA of the fixture file.
    struct TwoLevelFixture: Decodable {
        let units: Int
        let strata: Int
        let dfAmong: Int
        let dfWithin: Int
        let ssAmong: Double
        let ssWithin: Double
        let sigmaAmong: Double
        let sigmaWithin: Double
        let phiST: Double
    }

    /// One locus's AMOVAs.
    struct AMOVALocusFixture: Decodable {
        let locus: String
        let alleles: Int
        let geneCopies: TwoLevelFixture
        let genotypes: TwoLevelFixture
    }

    /// One locus's differentiation.
    struct DifferentiationFixture: Decodable {
        let locus: String
        let individuals: Int
        let strata: Int
        let alleles: Int
        let hs: Double
        let ht: Double
        let gst: Double
        let gstPrime: Double
        let dest: Double
    }

    /// The fixture file's new sections.
    struct Fixtures: Decodable {
        struct WC: Decodable { let locus: String; let theta: Double; let fIS: Double; let fIT: Double }
        struct WCMultilocus: Decodable { let theta: Double; let fIS: Double; let fIT: Double }
        struct AMOVAMultilocus: Decodable { let geneCopies: Double; let genotypes: Double }
        struct DifferentiationMultilocus: Decodable { let gst: Double; let gstPrime: Double; let dest: Double }

        let weirCockerham: [WC]
        let weirCockerhamMultilocus: WCMultilocus
        let amovaLocus: [AMOVALocusFixture]
        let amovaMultilocus: AMOVAMultilocus
        let differentiation: [DifferentiationFixture]
        let differentiationMultilocus: DifferentiationMultilocus
        let differentiationNeiChesser: [DifferentiationFixture]
        let differentiationNeiChesserMultilocus: DifferentiationMultilocus
        let differentiationUncorrected: [DifferentiationFixture]
        let differentiationUncorrectedMultilocus: DifferentiationMultilocus

        /// The per-locus and multilocus values of one Hs and Ht estimator.
        ///
        /// - Parameter estimator: The estimator.
        /// - Returns: R's per-locus and multilocus values for it.
        func differentiation(_ estimator: StructureSpec.Heterozygosity)
            -> (loci: [DifferentiationFixture], multilocus: DifferentiationMultilocus) {
            switch estimator {
            case .jost: (differentiation, differentiationMultilocus)
            case .neiChesser: (differentiationNeiChesser, differentiationNeiChesserMultilocus)
            case .uncorrected: (differentiationUncorrected, differentiationUncorrectedMultilocus)
            }
        }
    }
}
