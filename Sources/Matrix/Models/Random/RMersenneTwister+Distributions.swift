//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RMersenneTwister+Distributions.swift
//  Matrix
//
//  Random variates from RMersenneTwister in the order R's rexp(), rnorm(), rbinom(), rmultinom() and
//  sample.int(prob =) take them, so gstudio's simulations can be reproduced draw for draw. The binomial is
//  Kachitvichyanukul and Schmeiser's (1988) BTPE algorithm, with inversion for small means; the exponential
//  is Ahrens and Dieter's (1972) algorithm SA; the normal is by inversion. The gamma (Marsaglia and Tsang
//  2000) is not R's algorithm, so its draws agree with rgamma() in distribution only. Fixture:
//  Tests/MatrixTests/Fixtures/generate_random_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension RMersenneTwister {

    // MARK: - Continuous

    /// A standard exponential variate, as R's `rexp(1)`.
    ///
    /// - Returns: A positive number with mean 1.
    public mutating func exponential() -> Double {
        let table = Self.exponentialTable
        var a = 0.0
        var u = unifRand()
        while true {
            u += u
            if u > 1 { break }
            a += table[0]
        }
        u -= 1
        if u <= table[0] { return a + u }
        var i = 0
        var smallest = unifRand()
        repeat {
            smallest = min(smallest, unifRand())
            i += 1
        } while u > table[i]
        return a + smallest * table[0]
    }

    /// Partial sums of (ln 2)ᵏ / k!, which reach 1 in double precision by the sixteenth.
    private static let exponentialTable: [Double] = {
        var term = 1.0, sum = 0.0
        return (1...16).map { k in
            term *= log(2) / Double(k)
            sum += term
            return k == 16 ? 1 : sum
        }
    }()

    /// A normal variate, as R's `rnorm(1, mean, sd)` with the default inversion method.
    ///
    /// - Parameters:
    ///   - mean: The mean (default 0).
    ///   - standardDeviation: The standard deviation (default 1).
    /// - Returns: The variate.
    public mutating func normal(mean: Double = 0, standardDeviation: Double = 1) -> Double {
        let big = 134_217_728.0                       // 2^27: two uniforms give the quantile full precision
        let u = Double(Int(big * unifRand())) + unifRand()
        return mean + standardDeviation * standardNormalQuantile(u / big)
    }

    /// A gamma variate with unit scale, by Marsaglia and Tsang's (2000) method.
    ///
    /// R uses other algorithms, so these agree with `rgamma()` in distribution, not draw for draw.
    ///
    /// - Parameter shape: The shape, greater than 0.
    /// - Returns: A positive number with mean `shape`; with a very small shape it can round to 0.
    public mutating func gamma(shape: Double) -> Double {
        precondition(shape > 0, "a gamma variate needs a positive shape")
        if shape < 1 { return gamma(shape: shape + 1) * pow(unifRand(), 1 / shape) }
        let d = shape - 1.0 / 3
        let c = 1 / sqrt(9 * d)
        while true {
            let x = normal()
            let t = 1 + c * x
            guard t > 0 else { continue }
            let v = t * t * t
            if log(unifRand()) < 0.5 * x * x + d - d * v + d * log(v) { return d * v }
        }
    }

    // MARK: - Counts

    /// A binomial variate, as R's `rbinom(1, size, probability)`.
    ///
    /// - Parameters:
    ///   - size: The number of trials.
    ///   - probability: The chance of success in each, from 0 to 1.
    /// - Returns: The number of successes.
    public mutating func binomial(size: Int, probability: Double) -> Int {
        precondition(size >= 0 && probability >= 0 && probability <= 1, "not a binomial distribution")
        if size == 0 || probability == 0 { return 0 }
        if probability == 1 { return size }
        let p = min(probability, 1 - probability)
        let successes = Double(size) * p < 30 ? binomialByInversion(size, p) : binomialByRejection(size, p)
        return probability > 0.5 ? size - successes : successes
    }

    /// A binomial variate by walking up the distribution from 0, for means under 30.
    ///
    /// - Parameters:
    ///   - n: The number of trials.
    ///   - p: The chance of success, at most ½.
    /// - Returns: The number of successes.
    private mutating func binomialByInversion(_ n: Int, _ p: Double) -> Int {
        let q = 1 - p, r = p / q, g = r * Double(n + 1)
        var start = 1.0, base = q, exponent = n       // qⁿ by repeated squaring, as R raises it
        while exponent > 0 {
            if exponent & 1 == 1 { start *= base }
            exponent >>= 1
            if exponent > 0 { base *= base }
        }
        while true {
            var x = 0, f = start, u = unifRand()
            while x <= 110 {
                if u < f { return x }
                u -= f
                x += 1
                f *= g / Double(x) - r
            }
        }
    }

    /// A binomial variate by BTPE: a triangle, a parallelogram and two exponential tails over the scaled distribution.
    ///
    /// - Parameters:
    ///   - n: The number of trials.
    ///   - p: The chance of success, at most ½, with `n p` at least 30.
    /// - Returns: The number of successes.
    private mutating func binomialByRejection(_ n: Int, _ p: Double) -> Int {
        let q = 1 - p, np = Double(n) * p, r = p / q, g = r * Double(n + 1)
        let mode = np + p, m = Int(mode), npq = np * q
        let p1 = Double(Int(2.195 * sqrt(npq) - 4.6 * q)) + 0.5
        let xm = Double(m) + 0.5, xl = xm - p1, xr = xm + p1
        let c = 0.134 + 20.5 / (15.3 + Double(m))
        let left = (mode - xl) / (mode - xl * p), lambdaLeft = left * (1 + 0.5 * left)
        let right = (xr - mode) / (xr * q), lambdaRight = right * (1 + 0.5 * right)
        let p2 = p1 * (1 + c + c), p3 = p2 + c / lambdaLeft, p4 = p3 + c / lambdaRight

        while true {
            let u = unifRand() * p4
            var v = unifRand()
            if u <= p1 { return Int(xm - p1 * v + u) }
            let x: Int
            if u <= p2 {
                let at = xl + (u - p1) / c
                v = v * c + 1 - abs(xm - at) / p1
                if v > 1 || v <= 0 { continue }
                x = Int(at)
            } else if u > p3 {
                let at = xr - log(v) / lambdaRight
                if at >= Double(n + 1) { continue }
                x = Int(at)
                v = v * (u - p3) * lambdaRight
            } else {
                let at = xl + log(v) / lambdaLeft
                if at <= -1 { continue }
                x = Int(at)
                v = v * (u - p2) * lambdaLeft
            }

            let k = abs(x - m)
            if k <= 20 || Double(k) >= npq / 2 - 1 {
                var f = 1.0
                if m < x {
                    for i in (m + 1)...x { f *= g / Double(i) - r }
                } else if m > x {
                    for i in (x + 1)...m { f /= g / Double(i) - r }
                }
                if v <= f { return x }
            } else {
                let kd = Double(k)
                let slack = (kd / npq) * ((kd * (kd / 3 + 0.625) + 0.1666666666666) / npq + 0.5)
                let approximate = -kd * kd / (2 * npq), logV = log(v)
                if logV < approximate - slack { return x }
                if logV <= approximate + slack {
                    // Stirling's correction to each of the four factorials.
                    func correction(_ y: Double) -> Double {
                        let s = y * y
                        return (13860 - (462 - (132 - (99 - 140 / s) / s) / s) / s) / y / 166320
                    }
                    let x1 = Double(x + 1), f1 = Double(m + 1), z = Double(n + 1 - m), w = Double(n - x + 1)
                    let bound = xm * log(f1 / x1) + (Double(n - m) + 0.5) * log(z / w)
                        + Double(x - m) * log(w * p / (x1 * q))
                        + correction(f1) + correction(z) + correction(x1) + correction(w)
                    if logV <= bound { return x }
                }
            }
        }
    }

    /// Multinomial counts, as R's `rmultinom(1, size, probabilities)`.
    ///
    /// - Parameters:
    ///   - size: The number of objects to allocate.
    ///   - probabilities: The chance of each class; rescaled to sum to 1.
    /// - Returns: How many objects each class received.
    public mutating func multinomial(size: Int, probabilities: [Double]) -> [Int] {
        let total = probabilities.reduce(0, +)
        precondition(size >= 0 && total > 0 && probabilities.allSatisfy { $0 >= 0 }, "not a multinomial distribution")
        var counts = [Int](repeating: 0, count: probabilities.count)
        var left = size
        var rest = 1.0
        for k in 0..<(probabilities.count - 1) {
            let p = probabilities[k] / total
            if p > 0 {
                let share = p / rest
                counts[k] = share < 1 ? binomial(size: left, probability: share) : left
                left -= counts[k]
            }
            if left <= 0 { return counts }
            rest -= p
        }
        counts[probabilities.count - 1] = left
        return counts
    }

    // MARK: - Weighted sampling

    /// Draws with replacement and unequal probabilities, as R's `sample.int(n, size, TRUE, probabilities)`.
    ///
    /// R switches to Walker's alias method when 200 or more classes are each expected in the sample more than a tenth
    /// of a time; there these draws agree with R's in distribution only.
    ///
    /// - Parameters:
    ///   - size: The number of draws.
    ///   - probabilities: The chance of each index; rescaled to sum to 1.
    /// - Returns: **0-based** indices, in draw order.
    public mutating func sampleIndices(size: Int, probabilities: [Double]) -> [Int] {
        let total = probabilities.reduce(0, +)
        precondition(total > 0 && probabilities.allSatisfy { $0 >= 0 }, "probabilities must be non-negative")
        var p = probabilities.map { $0 / total }
        var order = Array(p.indices)
        Self.sortDescending(&p, with: &order)
        for i in 1..<max(p.count, 1) { p[i] += p[i - 1] }
        let last = p.count - 1
        return (0..<size).map { _ in
            let u = unifRand()
            var j = 0
            while j < last, u > p[j] { j += 1 }
            return order[j]
        }
    }

    /// Heapsorts values from large to small, carrying their indices. The order of ties is R's, which decides which
    /// index a uniform draw selects.
    ///
    /// - Parameters:
    ///   - values: The values, sorted in place.
    ///   - indices: Reordered alongside.
    private static func sortDescending(_ values: inout [Double], with indices: inout [Int]) {
        guard values.count > 1 else { return }
        var l = values.count / 2, end = values.count - 1
        while true {
            let value: Double, index: Int
            if l > 0 {
                l -= 1
                value = values[l]
                index = indices[l]
            } else {
                value = values[end]
                index = indices[end]
                values[end] = values[0]
                indices[end] = indices[0]
                end -= 1
                if end == 0 {
                    values[0] = value
                    indices[0] = index
                    return
                }
            }
            var i = l, j = 2 * l + 1
            while j <= end {
                if j < end, values[j] > values[j + 1] { j += 1 }
                guard value > values[j] else { break }
                values[i] = values[j]
                indices[i] = indices[j]
                i = j
                j = 2 * i + 1
            }
            values[i] = value
            indices[i] = index
        }
    }
}
