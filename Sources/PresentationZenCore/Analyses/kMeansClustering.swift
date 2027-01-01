//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  kMeansClustering.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.12.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Groups points by k-means, starting from randomly chosen points.
///
/// - Parameters:
///   - points: The points to group.
///   - k: The most clusters to make. There can't be more clusters than distinct points.
/// - Returns: The clusters, largest first: `k` of them, or one for each distinct point if there are fewer. Empty if
///   `points` is empty or `k` isn't positive.
func kMeansClustering(points: [Point3D], k: Int) -> [PointCluster] {
    guard k > 0, !points.isEmpty else { return [] }

    // Seeds must differ, or two clusters would compete for the same points. One pass over the shuffled points finds
    // them and ends even if there are fewer than `k`, as in an image of one color.
    var clusters = [PointCluster]()
    for point in points.shuffled() where !clusters.contains(where: { $0.center == point }) {
        clusters.append(PointCluster(center: point))
        if clusters.count == k { break }
    }

    // Assign points to closest cluster
    for p in points {
        let closest = findClosest(for: p, from: clusters)
        closest.points.append(p)
    }

    clusters.forEach { $0.updateCenter() }

    // Iterate
    for _ in 0 ..< 10 {

        // reassign points
        clusters.forEach {
            $0.points.removeAll()
        }

        for p in points {
            let closest = findClosest(for: p, from: clusters)
            closest.points.append(p)
        }

        // Determine convergence
        var converged = true

        clusters.forEach {
            let oldCenter = $0.center
            $0.updateCenter()
            if oldCenter.squaredDistance(to: $0.center) > 0.001 {
                converged = false
            }
        }
        if converged {
            //print("Converged. Took \(i) iterations")
            break;
        }
    }

    // Return
    return clusters.sorted(by: {$0.points.count > $1.points.count })
}
