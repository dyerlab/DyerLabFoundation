//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AMOVAAnalysis.swift
//  PopulationGenetics
//
//  Population genetics' names for Matrix's `VarianceDecompositionAnalysis`,
//  plus a constructor from individuals' genetic distances and stratum labels.
//  The ratio is always reported as Φ_ST, for one locus or many. A single
//  locus's AMOVA is not Weir & Cockerham's θ (it has no within-individual
//  level); that is `WeirCockerhamAnalysis`.
//
//  Created by Rodney Dyer on 2026.11.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// AMOVA as an `Analysis`.
public typealias AMOVAAnalysis = VarianceDecompositionAnalysis
