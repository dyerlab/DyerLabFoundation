//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultNote+AnalysisNote.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension ResultNote {

    /// Creates a note from one an analysis made.
    ///
    /// - Parameter note: The analysis's note: a warning, or an assumption, which is part of the methods.
    public init(_ note: AnalysisNote) {
        self.init(note.logType == .warning ? .warning : .method, note.message)
    }
}
