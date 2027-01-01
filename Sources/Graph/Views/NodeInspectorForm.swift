//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NodeInspectorForm.swift
//  Graph
//
//  Created by Rodney Dyer on 2025.05.21.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI
import CoreLocation

/// A form for changing a node's name, size and color.
struct NodeInspectorForm: View {
    /// Closes the form.
    /// The node.
    @Environment(\.dismiss) var dismiss
    @Binding var node: Node

    /// The form.
    var body: some View {
        VStack(alignment: .leading) {

            Form {
                TextField("Name", text: $node.name)
                TextField("Size", value: $node.size, formatter: NumberFormatter())
                ColorPicker("Color", selection: $node.color)
            }
            Spacer()
        }
    }
}

// MARK: - Previews

#Preview {
    NodeInspectorForm(node: .constant(Node(name: "BaC",
                                              size: 12.8707,
                                              color: Color.green,
                                              coordinate: CLLocationCoordinate2D(latitude: 26.59,
                                                                                  longitude: -111.79))))
}
