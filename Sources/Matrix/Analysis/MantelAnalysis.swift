//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MantelAnalysis.swift
//  Matrix
//
//  REDO FROM FIRST PRINCIPLES. This is a stub: it tests nothing.
//
//  The code that was here followed vegan's source, so it was removed. Write it again from the published test
//  (Mantel 1967, Cancer Research 27: 209–220) and this package's own tools, drawing permutations with
//  `RMersenneTwister` so that results can match gstudio's. Don't read or copy vegan's source, or the version of this
//  file in the git history. Check it by simulation: its false positive rate should be the nominal one.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// The place of a Mantel test of two distance matrices, which isn't implemented.
///
/// It checks and holds its input, but ``run(options:)`` returns `nil`. So do the analyses built on it: isolation by
/// distance and by graph distance.
public struct MantelAnalysis: Analysis {
    /// Always ``AnalysisType/mantel``.
    public static let analysisType: AnalysisType = .mantel

    /// The response distances, by row.
    public let response: [[Double]]
    /// The predictor distances, by row.
    public let predictor: [[Double]]
    /// The units' names.
    public let names: [String]
    /// The correlation coefficient.
    public let method: CorrelationMethod
    /// The outcome's label.
    public let tag: AnalysisTag
    /// What the response is called in a report.
    public var responseLabel = "the response distances"
    /// What the predictor is called in a report.
    public var predictorLabel = "the predictor distances"
    /// What the units are called in a report.
    public var unitLabel = "units"
    /// The number of pairs of units whose response is finite.
    public let pairCount: Int

    /// Creates the test.
    ///
    /// - Parameters:
    ///   - response: The response distances, a square matrix. Pairs that aren't finite are to be left out.
    ///   - predictor: The predictor distances among the same units, in the same order.
    ///   - names: The units' names (default `nil`, their numbers from 1).
    ///   - method: The correlation coefficient (default `.pearson`).
    ///   - tag: The outcome's label (default `AnalysisType.mantel.tag`).
    /// - Returns: `nil` if the matrices aren't square and of one size, there isn't a name for each unit, fewer than
    ///   three pairs have a finite response, or one of those pairs has no finite predictor.
    public init?(response: [[Double]],
                 predictor: [[Double]],
                 names: [String]? = nil,
                 method: CorrelationMethod = .pearson,
                 tag: AnalysisTag = AnalysisType.mantel.tag) {
        let count = response.count
        guard predictor.count == count, (response + predictor).allSatisfy({ $0.count == count }),
              names == nil || names?.count == count else { return nil }
        var pairs = 0
        for row in 0..<count {
            for column in 0..<count where column != row && response[row][column].isFinite {
                guard predictor[row][column].isFinite else { return nil }
                if column < row { pairs += 1 }
            }
        }
        guard pairs >= 3 else { return nil }
        self.response = response
        self.predictor = predictor
        self.names = names ?? (0..<count).map { String($0 + 1) }
        self.method = method
        self.tag = tag
        pairCount = pairs
    }

    /// Tests nothing yet.
    ///
    /// - Parameter options: The permutations and seed, which aren't used.
    /// - Returns: `nil`.
    public func run(options: AnalysisOptions) -> MantelOutcome? { nil }

    /// Tests nothing yet.
    ///
    /// - Parameters:
    ///   - options: The permutations and seed, which aren't used.
    ///   - observing: To be called after each permutation. It isn't called yet.
    /// - Returns: `nil`.
    public func run(options: AnalysisOptions, observing: (_ done: Int, _ value: Double) -> Bool) -> MantelOutcome? { nil }
}
