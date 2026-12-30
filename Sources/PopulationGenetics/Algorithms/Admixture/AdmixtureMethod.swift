//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureMethod.swift
//  PopulationGenetics
//
//  How admixture proportions are estimated, with each method's settings.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// How an ``AdmixtureAnalysis`` estimates ancestry, and its settings.
public enum AdmixtureMethod: Sendable, Hashable {

    /// Maximum likelihood by expectation–maximization, as in FRAPPE (Tang et al. 2005).
    ///
    /// The algorithm finds a local maximum, so it runs from several random starts and the best is kept. Each stops
    /// when the log-likelihood changes by less than `tolerance`, or after `maximumIterations`.
    case expectationMaximization(starts: Int = 10, maximumIterations: Int = 1000, tolerance: Double = 1e-6)

    /// The Bayesian sampler STRUCTURE uses (Pritchard et al. 2000), giving posterior means over `iterations` kept
    /// after `burnIn`.
    ///
    /// `alpha` is the Dirichlet parameter of the ancestry proportions (small values favour individuals with ancestry
    /// from one cluster) and `lambda` that of the allele frequencies. With `updatesAlpha`, `alpha` is only a starting
    /// value and is estimated from the data with a uniform prior on 0–10.
    case gibbs(burnIn: Int = 1000, iterations: Int = 2000, alpha: Double = 1, lambda: Double = 1,
               updatesAlpha: Bool = true)

    /// Whether every setting is usable.
    var isValid: Bool {
        switch self {
        case .expectationMaximization(let starts, let maximumIterations, let tolerance):
            starts > 0 && maximumIterations > 0 && tolerance > 0
        case .gibbs(let burnIn, let iterations, let alpha, let lambda, _):
            burnIn >= 0 && iterations > 1 && alpha > 0 && lambda > 0
        }
    }
}
