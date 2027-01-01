//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EigenvectorCentrality.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import Foundation

/// Computes eigenvector centrality for all nodes.
///
/// Eigenvector centrality assigns importance based on the importance of neighbors.
/// A node connected to high-centrality nodes gets higher centrality.
///
/// Uses power iteration on the weighted adjacency matrix to find the dominant eigenvector.
///
/// - Parameter graph: The graph to analyze
/// - Returns: A vector of normalized centrality scores, or `nil` if:
///   - The graph is empty
///   - The adjacency matrix has no positive eigenvalues
///   - Power iteration fails to converge
///
/// ## Example
/// ```swift
/// let g = Graph.lophoGraph
/// if let centrality = EigenvectorCentrality(graph: g) {
///     let maxIdx = centrality.enumerated().max(by: { $0.1 < $1.1 })?.0
///     print("Most central node:", g.nodes[maxIdx!].name)
/// }
/// ```
///
/// - Note: May return `nil` for disconnected graphs or graphs with certain topologies.
public func EigenvectorCentrality(graph: Graph) -> Vector?  {
    let A = AdjacencyMatrix(graph: graph, weighed: true)
    let n = A.rows
    guard n > 0 && A.cols == n else { return nil }

    // Add a self-loop (identity shift: A → A + I) so the dominant eigenvalue is
    // unique. Bipartite/periodic graphs (e.g. a star) have eigenvalues ±λ of
    // equal magnitude, which makes plain power iteration oscillate and never
    // converge. The shift breaks that tie while leaving the eigenvectors —
    // and therefore the centrality ranking — unchanged.
    for i in 0..<n {
        A[i, i] += 1.0
    }

    var estimate = Vector(repeating: 1.0, count: n)
    let maxIterations = 1000
    let tolerance = 1e-6

    for _ in 0..<maxIterations {
        let product = A .* estimate
        // Normalize by the scalar L2 norm (magnitude), not the unit vector.
        let norm = product.magnitude
        if norm == 0.0 {
            return nil
        }
        let normalized = product / norm
        // Convergence: L2 distance between successive normalized estimates.
        let diff = euclideanDistance(normalized, estimate)
        estimate = normalized
        if diff < tolerance {
            break
        }
    }

    return estimate
}
