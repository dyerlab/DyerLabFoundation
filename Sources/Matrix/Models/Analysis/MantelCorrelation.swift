//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MantelCorrelation.swift
//  Matrix
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The correlation of two distance matrices over their pairs of units, for any relabelling of the predictor's.
///
/// What doesn't change between relabellings is worked out once. With `y` centred over the pairs used, the sum of
/// `x · y` is already the cross-product about the means.
struct MantelCorrelation: Sendable {

    /// The pairs with a finite response: each column in turn, down its rows below the diagonal.
    let pairs: [(row: Int, column: Int)]

    /// The number of units in each matrix.
    private let unitCount: Int
    /// The predictor row by row, about its mean; ranked if the ranks are the same for every relabelling.
    private let x: [Double]
    /// The response (or its ranks) for each pair, about its mean.
    private let y: [Double]
    /// The response's sum of squares about its mean; 0 if the response is constant.
    private let sumOfSquaresY: Double
    /// Below this, the predictor is constant but for rounding.
    private let smallestSumOfSquaresX: Double
    /// Whether the predictor has to be ranked again for every relabelling, as its pairs change with it.
    private let ranksEachTime: Bool

    /// Prepares the matrices.
    ///
    /// - Parameters:
    ///   - response: The response, square and symmetric.
    ///   - predictor: The predictor, square, symmetric and finite, of the same size.
    ///   - method: The correlation coefficient.
    init(response: [[Double]], predictor: [[Double]], method: CorrelationMethod) {
        let n = response.count
        let all = (0..<n).flatMap { column in ((column + 1)..<max(n, column + 1)).map { (row: $0, column: column) } }
        let used = all.filter { response[$0.row][$0.column].isFinite }
        var x = [Double](repeating: 0, count: n * n)
        var values = all.map { predictor[$0.row][$0.column] }
        if method == .spearman, used.count == all.count { values = averageRanks(values) }
        let meanX = values.reduce(0, +) / Double(max(values.count, 1))
        for (pair, value) in zip(all, values) {
            x[pair.row * n + pair.column] = value - meanX
            x[pair.column * n + pair.row] = value - meanX
        }
        var y = used.map { response[$0.row][$0.column] }
        if method == .spearman { y = averageRanks(y) }
        let meanY = y.reduce(0, +) / Double(max(y.count, 1))
        y = y.map { $0 - meanY }

        unitCount = n
        pairs = used
        self.x = x
        self.y = y
        // A constant response leaves only rounding.
        let squares = y.reduce(0) { $0 + $1 * $1 }
        sumOfSquaresY = squares > 1e-24 * Double(y.count) * meanY * meanY ? squares : 0
        smallestSumOfSquaresX = 1e-24 * Double(used.count) * meanX * meanX
        ranksEachTime = method == .spearman && used.count < all.count
    }

    /// The correlation once the predictor's units are relabelled.
    ///
    /// - Parameter order: The unit of the predictor that takes each place.
    /// - Returns: The correlation, or `.nan` if either matrix is constant over the pairs.
    func value(relabelled order: [Int]) -> Double {
        if ranksEachTime {
            let moved = pairs.map { x[order[$0.row] * unitCount + order[$0.column]] }
            return pearsonCorrelation(averageRanks(moved), y)
        }
        var sum = 0.0, squares = 0.0, products = 0.0
        for (index, pair) in pairs.enumerated() {
            let value = x[order[pair.row] * unitCount + order[pair.column]]
            sum += value
            squares += value * value
            products += value * y[index]
        }
        let sumOfSquaresX = squares - sum * sum / Double(pairs.count)
        guard sumOfSquaresX > 1e-14 * squares, sumOfSquaresX > smallestSumOfSquaresX,
              sumOfSquaresY > 0 else { return .nan }
        return products / (sumOfSquaresX * sumOfSquaresY).squareRoot()
    }
}
