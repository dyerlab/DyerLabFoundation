//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestReading.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// What the reader made of the user's words.
public enum RequestReading: Hashable, Sendable {
    /// Requests for the service. Several are carried out in turn, each on the dataset the one before it made.
    case requests([AnalysisRequest])
    /// Words it understood but can't act on, with what to do instead.
    case refusal(String)
    /// Words that name no analysis it knows.
    case unrecognized
}
