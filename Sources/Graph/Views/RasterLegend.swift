//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RasterLegend.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if !os(watchOS)
import Matrix
import SwiftUI

/// The layer name over a colour bar labelled with its lowest and highest values.
struct RasterLegend: View {
    /// The raster's name.
    let name: String
    /// The colors.
    let colorRamp: RasterColorRamp
    /// The values at the two ends of the colors.
    let range: ClosedRange<Float>

    /// The name, the colors and the values at their ends.
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.caption.bold())
            LinearGradient(stops: colorRamp.stops.map {
                Gradient.Stop(color: Color(red: $0.red, green: $0.green, blue: $0.blue), location: $0.position)
            }, startPoint: .leading, endPoint: .trailing)
            .frame(width: 160, height: 10)
            .clipShape(.rect(cornerRadius: 2))
            HStack {
                Text(range.lowerBound, format: .number.precision(.significantDigits(4)))
                Spacer()
                Text(range.upperBound, format: .number.precision(.significantDigits(4)))
            }
            .font(.caption2.monospacedDigit())
        }
        .frame(width: 160)
        .padding(8)
        .background(.regularMaterial, in: .rect(cornerRadius: 8))
    }
}

// MARK: - Previews

#Preview {
    RasterLegend(name: "Elevation (m)", colorRamp: .viridis, range: 0...2_150)
        .padding()
}
#endif
