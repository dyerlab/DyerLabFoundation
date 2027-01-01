//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ContigMap.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2025.06.25.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A visualization of loci positions along a genomic contig.
///
/// Displays loci as markers along a linear representation of a chromosome or contig.
/// Currently a placeholder for future implementation.
struct ContigMap: View {
    /// The loci to display on the contig map.
    var loci: [Locus]

    /// Where the first locus is.
    private var scaleMin: Double {
        if let locus = loci.first {
            return Double(locus.location)
        } else {
            return 0.0
        }
    }

    /// Where the last locus is.
    private var scaleMax: Double {
        if let locus = loci.last {
            return Double(locus.location)
        } else {
            return 1.0
        }
    }

    /// An empty space: the map isn't drawn yet.
    var body: some View {
        VStack {
            Spacer()

        }
    }
}

#if DEBUG

// MARK: - Previews

#Preview {
    ContigMap(loci: PopulationGeneticsPreviewData.exampleLoci)
}
#endif
