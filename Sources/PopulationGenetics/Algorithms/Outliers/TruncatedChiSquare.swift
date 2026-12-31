//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TruncatedChiSquare.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// A chi-square distribution stretched to some mean, fitted to the values between two limits.
///
/// With neutral loci among independent populations, Fst varies about its mean nearly as a chi-square does about its
/// degrees of freedom (Lewontin & Krakauer 1973). Whitlock and Lotterhos (2015) estimate the mean and degrees of
/// freedom from the loci in the middle alone, so that selected loci in the tails don't affect them.
struct TruncatedChiSquare: Sendable, Equatable {
    /// The mean of the whole distribution, not only of the part between the limits.
    let mean: Double
    /// The degrees of freedom, which needn't be whole.
    let degreesOfFreedom: Double

    /// Fits the distribution by maximum likelihood.
    ///
    /// A value x between the limits a and b has the density f(x) / (F(b) − F(a)). As a gamma distribution of shape h
    /// (half the degrees of freedom) and rate h / mean, the log-likelihood needs only the values' mean and mean
    /// logarithm. It is concave in the shape and rate, so it has a single peak in the rate for any shape, and so has
    /// the height of those peaks in the shape.
    ///
    /// - Parameters:
    ///   - values: The values; those outside the limits are ignored.
    ///   - lower: The lower limit.
    ///   - upper: The upper limit (default infinity).
    /// - Returns: `nil` with fewer than 20 positive values between the limits, or if they are all the same.
    init?(fitting values: some Sequence<Double>, from lower: Double, to upper: Double = .infinity) {
        var count = 0.0, sum = 0.0, logSum = 0.0, least = Double.infinity, most = 0.0
        for x in values where x > 0 && x >= lower && x <= upper {
            count += 1
            sum += x
            logSum += log(x)
            least = min(least, x)
            most = max(most, x)
        }
        guard count >= 20, least < most else { return nil }
        // Working in units of the mean keeps the search range the same for any data.
        let unit = sum / count, meanLog = logSum / count - log(unit), a = lower / unit, b = upper / unit

        func height(_ logShape: Double, _ logMean: Double) -> Double {
            let shape = exp(logShape), rate = shape / exp(logMean)
            let between = regularizedUpperIncompleteGamma(shape, max(0, rate * a))
                - (b.isFinite ? regularizedUpperIncompleteGamma(shape, rate * b) : 0)
            guard between > 0 else { return -.infinity }
            return shape * log(rate) - lgamma(shape) + (shape - 1) * meanLog - rate - log(between)
        }
        func bestMean(_ logShape: Double) -> (at: Double, height: Double) {
            Self.peak(from: log(0.02), to: log(5)) { height(logShape, $0) }
        }
        let shape = Self.peak(from: log(0.05), to: log(2000)) { bestMean($0).height }.at
        mean = exp(bestMean(shape).at) * unit
        degreesOfFreedom = 2 * exp(shape)
    }

    /// The chance of a value at least this large.
    ///
    /// - Parameter value: The value.
    /// - Returns: The upper tail's probability.
    func upperTail(_ value: Double) -> Double {
        chiSquareUpperTail(value * degreesOfFreedom / mean, degreesOfFreedom: degreesOfFreedom)
    }

    /// Finds the top of a curve with one peak by golden sections.
    private static func peak(from low: Double, to high: Double, _ curve: (Double) -> Double)
        -> (at: Double, height: Double) {
        let ratio = (5.0.squareRoot() - 1) / 2
        var low = low, high = high
        var left = high - ratio * (high - low), right = low + ratio * (high - low)
        var atLeft = curve(left), atRight = curve(right)
        while high - low > 1e-5 {
            // Where the curve can't be computed, the limits are far into a tail, which only a larger value cures.
            if atLeft > atRight {
                (high, right, atRight) = (right, left, atLeft)
                left = high - ratio * (high - low)
                atLeft = curve(left)
            } else {
                (low, left, atLeft) = (left, right, atRight)
                right = low + ratio * (high - low)
                atRight = curve(right)
            }
        }
        return atLeft > atRight ? (left, atLeft) : (right, atRight)
    }
}
