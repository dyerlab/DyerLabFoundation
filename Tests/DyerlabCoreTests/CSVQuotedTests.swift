//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CSVQuotedTests.swift
//  DyerlabCoreTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import DyerlabCore

@Suite("String.csvQuoted")
struct CSVQuotedTests {

    @Test("quotes fields per RFC 4180")
    func quoting() {
        #expect("plain".csvQuoted == "\"plain\"")
        #expect("say \"hi\", ok".csvQuoted == "\"say \"\"hi\"\", ok\"")
    }
}
