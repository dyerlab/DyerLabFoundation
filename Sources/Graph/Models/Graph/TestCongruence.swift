//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TestCongruence.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Tests the distance congruence between two graphs — a port of gstudio's
/// `test_congruence()`.
///
/// Computes each graph's all-pairs shortest-path distance matrix over the nodes
/// they share, then correlates the lower-triangle distances (dropping any pair
/// unreachable in either graph) with a two-sided Pearson test.
///
/// - Parameters:
///   - graph1: The first graph.
///   - graph2: The second graph.
/// - Returns: A ``CongruenceTest``, or `nil` if the graphs share no nodes,
///   fewer than three node pairs are finite in both, or the correlation is
///   undefined (a constant distance vector).
public func TestCongruence(_ graph1: Graph, _ graph2: Graph) -> CongruenceTest? {
    let names2 = Set(graph2.nodes.map { $0.name })
    let common = graph1.nodes.map { $0.name }.filter { names2.contains($0) }
    guard common.count >= 3 else { return nil }

    let distance1 = graph1.inducedSubgraph(nodeNames: common).weightedDistanceMatrix()
    let distance2 = graph2.inducedSubgraph(nodeNames: common).weightedDistanceMatrix()

    // inducedSubgraph preserves `common` order, so both matrices are indexed
    // identically and the lower triangle lines up pair-for-pair.
    var d1: [Double] = []
    var d2: [Double] = []
    for i in 1..<common.count {
        for j in 0..<i {
            let a = distance1[i, j]
            let b = distance2[i, j]
            guard a.isFinite, b.isFinite else { continue }
            d1.append(a)
            d2.append(b)
        }
    }

    let n = d1.count
    guard n >= 3 else { return nil }

    let r = pearsonCorrelation(d1, d2)
    guard r.isFinite else { return nil }

    let df = Double(n - 2)
    let statistic = r * (df / (1.0 - r * r)).squareRoot()
    let pValue = studentTTwoSidedPValue(statistic, degreesOfFreedom: df)

    return CongruenceTest(correlation: r, statistic: statistic, df: n - 2, pValue: pValue, n: n)
}
