//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityType+Capability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension DiversityType {

    /// The statistics computed from allele frequencies, with the words people use for them.
    static let capabilityChoices: [ParameterChoice] = frequencyStatistics.map { type in
        let synonyms: [String] = switch type {
        case .A: ["number of alleles", "alleles", "allele count"]
        case .A95: ["common alleles"]
        case .Ae: ["effective alleles"]
        case .Ho: ["observed"]
        case .He: ["gene diversity", "expected", "Hs"]
        case .Fis: ["inbreeding", "F"]
        case .Sh: ["Shannon", "Shannon diversity"]
        case .Pex: ["exclusion probability"]
        case .MAF: ["minor allele frequency"]
        default: []
        }
        return ParameterChoice(type.rawValue, type.name, synonyms: synonyms)
    }
}
