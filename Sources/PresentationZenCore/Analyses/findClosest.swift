//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  findClosest.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The cluster whose center is nearest a point.
///
/// - Parameters:
///   - p: The point.
///   - clusters: The clusters, at least one.
/// - Returns: The nearest cluster, the first if several are as near.
func findClosest(for p : Point3D, from clusters: [PointCluster]) -> PointCluster {
    return clusters.min(by: {$0.center.squaredDistance(to: p) < $1.center.squaredDistance(to: p)})!
}
