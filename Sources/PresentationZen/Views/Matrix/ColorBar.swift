//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ColorBar.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import SwiftUI

/// The colors of a heatmap, with the values at their ends and the units between.
struct ColorBar: View {
    /// The colors.
    let ramp: RasterColorRamp
    /// The lowest and highest values, or `nil` if there are none.
    let range: ClosedRange<Double>?
    /// What the values are measured in, or `nil`.
    let units: String?

    /// The bar and its numbers.
    var body: some View {
        HStack(spacing: 4) {
            LinearGradient(colors: (0...10).reversed().map { step in
                let color = ramp.color(at: Double(step) / 10)
                return Color(red: color.red, green: color.green, blue: color.blue)
            }, startPoint: .top, endPoint: .bottom)
            .frame(width: 12)
            .border(.separator)
            VStack(alignment: .leading) {
                Text(Self.text(range?.upperBound))
                Spacer()
                if let units { Text(units).foregroundStyle(.secondary) }
                Spacer()
                Text(Self.text(range?.lowerBound))
            }
            .font(.caption2)
            .monospacedDigit()
        }
    }

    /// A value to two decimals, or none if it is large.
    ///
    /// - Parameter value: The value.
    /// - Returns: The value as text, or a dash if there is none.
    static func text(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "–" }
        return value.formatted(.number.precision(.fractionLength(abs(value) >= 100 ? 0 : 2)))
    }
}

// MARK: - Previews

#Preview {
    ColorBar(ramp: .viridis, range: 0...1250, units: "km")
        .frame(width: 64, height: 240)
        .padding()
}
