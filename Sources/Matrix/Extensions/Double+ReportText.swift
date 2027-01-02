//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Double+ReportText.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension Double {

    /// The number in full for a sentence that is saved, such as `1,250.5`, whatever the Mac's region.
    ///
    /// For an estimate, use ``AnalysisReport/number(_:)``, which rounds.
    var reportText: String { formatted(.number.locale(Locale(identifier: "en_US"))) }
}
