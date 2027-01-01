//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeFrequencyTable.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2024.05.04.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A horizontally scrollable table displaying allele names and their frequencies.
///
/// Each column shows an allele name (bold) above its frequency value,
/// formatted to four decimal places.
struct GenotypeFrequencyTable: View {
    /// The frequency data to display.
    var freq: GenotypeFrequencies

    /// A column for each allele.
    var columns: [GridItem] {
        Array(repeating: GridItem.init(), count: freq.alleles.count)
    }

    /// Each allele above its frequency.
    var body: some View {
        ScrollView(.horizontal)  {
            LazyVGrid(columns: self.columns, content: {
                ForEach(freq.alleles, id: \.self) { allele in
                    VStack {
                        Text(allele)
                            .bold()
                        Text(freq.frequency(for: allele), format: .number.rounded(increment: 0.0001))
                            .fixedSize()
                    }
                }
            })
        }
    }
}

// MARK: - Previews

#Preview {
    GenotypeFrequencyTable(freq: GenotypeFrequencies.defaultFrequencies)
}
