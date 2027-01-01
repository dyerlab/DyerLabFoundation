//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Point3DTests.swift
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

@Suite("Point3D")
struct Point3DTests {

    @Test("zero constant is (0,0,0)")
    func zeroConstant() {
        #expect(Point3D.zero == Point3D(0, 0, 0))
    }

    @Test("equality compares all three components")
    func equality() {
        #expect(Point3D(1, 2, 3) == Point3D(1, 2, 3))
        #expect(Point3D(1, 2, 3) != Point3D(1, 2, 4))
    }

    @Test("squaredDistance computes correct value")
    func squaredDistance() {
        // (3,4,0) from origin → 9+16+0 = 25
        #expect(Point3D.zero.squaredDistance(to: Point3D(3, 4, 0)) == 25.0)
        #expect(Point3D(1, 1, 1).squaredDistance(to: Point3D(1, 1, 1)) == 0.0)
    }

    @Test("addition operator sums components")
    func addition() {
        #expect(Point3D(1, 2, 3) + Point3D(4, 5, 6) == Point3D(5, 7, 9))
    }

    @Test("division by scalar divides each component")
    func division() {
        #expect(Point3D(4, 6, 8) / 2 == Point3D(2, 3, 4))
    }
}
