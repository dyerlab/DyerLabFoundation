//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataTableMatrixTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Matrix
@testable import PresentationZen
@testable import PresentationZenCore

@Suite("DataTable ↔ Matrix bridge")
struct DataTableMatrixTests {

    @Test("init(matrix:) maps columns and binds a label role")
    func fromMatrix() {
        let m = Matrix(2, 2, Vector([1, 2, 3, 4]))
        m.rowNames = ["r0", "r1"]
        m.colNames = ["c0", "c1"]
        let t = DataTable(matrix: m)
        #expect(t.rowCount == 2)
        #expect(t.column("c0") == [1, 3])
        #expect(t.column("c1") == [2, 4])
        #expect(t.column(for: .label) == "Label")
    }

    @Test("asMatrix round-trips numeric columns and carries row labels")
    func toMatrix() {
        let t = DataTable(numbers: ["a": [1, 2], "b": [3, 4]],
                          strings: ["Label": ["r0", "r1"]],
                          roles: [.label: "Label"])
        let m = t.asMatrix(["a", "b"])
        #expect(m.rows == 2)
        #expect(m.cols == 2)
        #expect(m[0, 0] == 1)
        #expect(m[0, 1] == 3)
        #expect(m[1, 0] == 2)
        #expect(m[1, 1] == 4)
        #expect(m.rowNames == ["r0", "r1"])
        #expect(m.colNames == ["a", "b"])
    }

    @Test("init(vector:) builds a single y-bound column")
    func vectorInit() {
        let t = DataTable(vector: Vector([1, 2, 3]), name: "v")
        #expect(t.column("v") == [1, 2, 3])
        #expect(t.column(for: .y) == "v")
    }
}
