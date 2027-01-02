//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  VarianceParts.swift
//  PopulationGenetics
//
//  The analysis of variance at one locus, or summed over loci. Sums of
//  squares and variance components add across loci; degrees of freedom only
//  when every locus has the same, since loci genotyped in different numbers of
//  individuals have no single df between them.
//
//  Created by Rodney Dyer on 2026.11.07.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Sums of squares, degrees of freedom and variance components, outermost source first.
struct VarianceParts: Sendable, Equatable {

    /// The sums of squares.
    var ss: [Double]
    /// The degrees of freedom, summed over loci.
    private var summedDF: [Int]
    /// The loci added up.
    private var lociCount = 1
    /// The mean squares, summed over loci.
    private(set) var ms: [Double]
    /// Whether the loci have different degrees of freedom, as when some genotypes are missing.
    private(set) var hasVaryingDF = false
    /// The variance components.
    var sigma: [Double]

    /// The degrees of freedom: their mean over loci, which is each locus's own where all have the same.
    var df: [Double] { summedDF.map { Double($0) / Double(lociCount) } }

    /// Creates the parts of one locus, or of loci with the same units.
    ///
    /// - Parameters:
    ///   - ss: The sums of squares, outermost source first.
    ///   - df: Their degrees of freedom.
    ///   - sigma: The variance components.
    init(ss: [Double], df: [Int], sigma: [Double]) {
        self.ss = ss
        summedDF = df
        ms = zip(ss, df).map { $0 / Double($1) }
        self.sigma = sigma
    }

    /// The share of the variance among strata: Φ_ST, or θ for Weir & Cockerham's three sources.
    var amongShare: Double { sigma[0] / sigma.reduce(0, +) }

    /// The parts of an analysis of units among strata, from the total and within-strata sums of squares.
    ///
    /// The variance components follow Excoffier et al. (1992): `σ²_within = SS_within/(M − r)` and
    /// `σ²_among = (SS_among/(r − 1) − σ²_within)/n₀`, with `n₀ = (M − Σmᵢ²/M)/(r − 1)`.
    ///
    /// - Parameters:
    ///   - total: The total sum of squares.
    ///   - within: The sum of squares within strata.
    ///   - sizes: The units in each stratum with any.
    /// - Returns: The parts, or `nil` without two strata and more units than strata.
    static func twoLevel(total: Double, within: Double, sizes: [Double]) -> VarianceParts? {
        let r = sizes.count
        let m = sizes.reduce(0, +)
        guard r >= 2, m > Double(r) else { return nil }
        let n0 = (m - sizes.reduce(0) { $0 + $1 * $1 } / m) / Double(r - 1)
        let sigmaWithin = within / (m - Double(r))
        let sigmaAmong = ((total - within) / Double(r - 1) - sigmaWithin) / n0
        return VarianceParts(ss: [total - within, within], df: [r - 1, Int(m) - r],
                             sigma: [sigmaAmong, sigmaWithin])
    }

    /// Adds two loci's parts.
    ///
    /// - Parameters:
    ///   - lhs: One locus or sum.
    ///   - rhs: Another, with the same sources.
    /// - Returns: The sum. Its mean squares add up as its variance components do, so they still estimate them.
    static func + (lhs: VarianceParts, rhs: VarianceParts) -> VarianceParts {
        var sum = lhs
        sum.ss = zip(lhs.ss, rhs.ss).map(+)
        sum.ms = zip(lhs.ms, rhs.ms).map(+)
        sum.sigma = zip(lhs.sigma, rhs.sigma).map(+)
        sum.hasVaryingDF = lhs.hasVaryingDF || rhs.hasVaryingDF || lhs.df != rhs.df
        sum.summedDF = zip(lhs.summedDF, rhs.summedDF).map(+)
        sum.lociCount = lhs.lociCount + rhs.lociCount
        return sum
    }
}

extension Optional where Wrapped == VarianceParts {
    /// Adds parts that may be missing at a locus.
    ///
    /// - Parameters:
    ///   - lhs: One locus or sum.
    ///   - rhs: Another.
    /// - Returns: Their sum, or whichever is there.
    static func + (lhs: VarianceParts?, rhs: VarianceParts?) -> VarianceParts? {
        switch (lhs, rhs) {
        case let (l?, r?): l + r
        case let (l?, nil): l
        case let (nil, r): r
        }
    }
}
