//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PointClusterTests.swift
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

@Suite("PointCluster")
struct PointClusterTests {

    @Test("estimateCenter returns zero for empty cluster")
    func emptyCenterEstimate() {
        let cluster = PointCluster(center: Point3D.zero)
        #expect(cluster.estimateCenter() == Point3D.zero)
    }

    @Test("estimateCenter computes centroid of points")
    func centroid() {
        let cluster = PointCluster(center: Point3D.zero)
        cluster.points = [Point3D(0, 0, 0), Point3D(6, 0, 0), Point3D(3, 0, 0)]
        let center = cluster.estimateCenter()
        #expect(abs(center.x - 3.0) < 0.001)
        #expect(center.y == 0)
        #expect(center.z == 0)
    }

    @Test("updateCenter picks the actual point nearest to centroid")
    func updateCenter() {
        let cluster = PointCluster(center: Point3D.zero)
        // centroid = (5/3, 0, 0) ≈ 1.667; nearest actual point is (2, 0, 0)
        cluster.points = [Point3D(0, 0, 0), Point3D(3, 0, 0), Point3D(2, 0, 0)]
        cluster.updateCenter()
        #expect(cluster.center == Point3D(2, 0, 0))
    }

    @Test("updateCenter does nothing for empty cluster")
    func updateCenterEmpty() {
        let original = Point3D(1, 2, 3)
        let cluster = PointCluster(center: original)
        cluster.updateCenter()
        #expect(cluster.center == original)
    }
}
