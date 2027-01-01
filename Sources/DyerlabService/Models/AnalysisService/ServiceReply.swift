//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ServiceReply.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// What a request gave.
public struct ServiceReply: Sendable {
    /// The result's id, such as `r1`, for reading more of it.
    public let id: String
    /// The result.
    public let result: ResultDocument
    /// The dataset it made, now open, if any.
    public let dataset: DatasetRecord?
}
