//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KMeansClusteringTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if os(macOS)
import AppKit
#endif
import Foundation
import Testing
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("kMeansClustering")
struct KMeansClusteringTests {

    @Test("returns exactly k clusters")
    func clusterCount() {
        let points = (0..<12).map { i in Point3D(CGFloat(i), 0, 0) }
        let clusters = kMeansClustering(points: points, k: 3)
        #expect(clusters.count == 3)
    }

    @Test("all input points are assigned to exactly one cluster")
    func completeAssignment() {
        let points = (0..<9).map { i in Point3D(CGFloat(i), 0, 0) }
        let clusters = kMeansClustering(points: points, k: 3)
        let totalAssigned = clusters.reduce(0) { $0 + $1.points.count }
        #expect(totalAssigned == points.count)
    }

    @Test("clusters are sorted descending by point count")
    func sortedBySize() {
        let points = (0..<10).map { i in Point3D(CGFloat(i), 0, 0) }
        let clusters = kMeansClustering(points: points, k: 3)
        for i in 0 ..< clusters.count - 1 {
            #expect(clusters[i].points.count >= clusters[i + 1].points.count)
        }
    }

    @Test("k=1 assigns all points to a single cluster")
    func singleCluster() {
        let points = (0..<8).map { i in Point3D(CGFloat(i), 0, 0) }
        let clusters = kMeansClustering(points: points, k: 1)
        #expect(clusters.count == 1)
        #expect(clusters[0].points.count == 8)
    }

    @Test("fewer distinct points than k gives one cluster for each")
    func fewerDistinctPointsThanClusters() {
        let same = [Point3D](repeating: Point3D(1, 1, 1), count: 20)
        #expect(kMeansClustering(points: same, k: 3).map(\.points.count) == [20])

        let two = same + [Point3D(0, 0, 0)]
        #expect(kMeansClustering(points: two, k: 5).map(\.points.count) == [20, 1])
    }

    @Test("no points or no clusters gives an empty result")
    func nothingToCluster() {
        #expect(kMeansClustering(points: [], k: 3).isEmpty)
        #expect(kMeansClustering(points: [Point3D.zero], k: 0).isEmpty)
    }

    #if os(macOS)
    @Test("an image of one color finishes and gives few colors")
    func flatImage() {
        let image = DLImage(size: CGSize(width: 50, height: 50), flipped: false) { rect in
            NSColor.red.setFill()
            rect.fill()
            return true
        }
        #expect(image.mainColors(groups: 4).count == 1)
    }
    #endif
}
