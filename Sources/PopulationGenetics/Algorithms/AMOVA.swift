//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AMOVA.swift
//  PopulationGenetics
//
//  Domain vocabulary layered onto Matrix's DistanceVarianceDecomposition —
//  the distance-based random-effects variance decomposition population
//  genetics calls AMOVA. The computation itself lives in Matrix precisely
//  because it has no genetics content; this file is the thin translation
//  layer back to this field's names, per the same reasoning documented on
//  `DistanceVarianceDecompositionResult.varianceRatio` and `AnalysisTag`
//  (Matrix): the foundation stays domain-neutral, every field picks its own
//  vocabulary as an extension.
//
//  Created by Rodney Dyer on 2026.07.14.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Analysis of molecular variance: the population-genetics name for `DistanceVarianceDecomposition`.
public typealias AMOVA = DistanceVarianceDecomposition
