//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Parts.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PopulationGenetics
import PresentationZen

/// The facts about a dataset's populations as columns, since the genotype tables have no place for them.
extension ImportedDataset {

    /// The `populations` part, or nothing if the dataset has no such facts.
    var parts: [StoredPart] {
        populationColumns.isEmpty ? [] : [StoredPart(name: "populations", columns: populationColumns)]
    }

    /// The populations' names in the column `name`, and a column for each fact.
    var populationColumns: [FigureColumn] {
        get {
            guard !attributes.isEmpty else { return [] }
            let names = attributes.keys.sorted()
            return [FigureColumn(name: "name", values: .text(names))] + attributeColumns(for: names)
        }
        set {
            attributes = [:]
            guard case .text(let names) = newValue.first?.values else { return }
            for column in newValue.dropFirst() where column.values.count == names.count {
                for (index, name) in names.enumerated() {
                    guard let name else { continue }
                    switch column.values {
                    case .numbers(let values):
                        attributes[name, default: StratumAttributes()].numbers[column.name] = values[index]
                    case .text(let values):
                        attributes[name, default: StratumAttributes()].text[column.name] = values[index]
                    case .dates: continue
                    }
                }
            }
        }
    }
}
