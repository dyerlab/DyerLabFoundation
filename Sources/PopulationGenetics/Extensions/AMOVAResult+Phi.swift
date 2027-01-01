//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AMOVAResult+Phi.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AMOVAResult {
    /// Population genetics' Φ_ST — this field's label for the generic
    /// among/total variance ratio, used for every AMOVA in this package
    /// (individuals or paternal gametes) rather than GenAlEx's Φ_PT.
    ///
    /// Weir & Cockerham's θ is *not* this ratio for one locus: a genotype-level
    /// AMOVA has no within-individual level, so it departs from θ whenever
    /// genotypes depart from Hardy–Weinberg. θ is ``WeirCockerhamAnalysis``.
    public var phi: Double { varianceRatio }
}
