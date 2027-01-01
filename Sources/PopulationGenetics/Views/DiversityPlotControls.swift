//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityPlotControls.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.11.06.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// The controls that define a diversity plot.
///
/// Only those relevant to the current response and predictor are shown, in an area whose height
/// never changes so the plot above doesn't resize as they come and go. A window too narrow for a
/// row scrolls it sideways. Given a `plot` action, the first row starts with a Plot button, so a page
/// can wait to compute until the user asks.
public struct DiversityPlotControls: View {
    /// The height of the control area: three rows of controls and their spacing.
    private static let height = 108.0

    /// The plot being defined.
    @Binding public var spec: DiversityPlotSpec
    /// The choices the project's data offers.
    public let options: DiversityPlotOptions
    /// Whether the plot is being computed.
    public let isPlotting: Bool
    /// The page's action button (such as Plot or Run), or `nil` for none.
    public let action: Action?

    /// A button shown first in the controls.
    public struct Action {
        /// The button's title.
        public let title: String
        /// Its help text.
        public let help: String
        /// What it does.
        public let perform: () -> Void

        /// Creates the button.
        ///
        /// - Parameters:
        ///   - title: The button's title.
        ///   - help: Its help text.
        ///   - perform: What it does.
        public init(_ title: String, help: String, perform: @escaping () -> Void) {
            self.title = title
            self.help = help
            self.perform = perform
        }
    }

    // MARK: - Initialization

    /// Creates the controls.
    ///
    /// - Parameters:
    ///   - spec: The plot being defined.
    ///   - options: The choices the project's data offers.
    ///   - isPlotting: Whether the plot is being computed (default `false`), which disables the action.
    ///   - action: The button shown first, with ⌘↩; `nil` (the default) for none.
    public init(spec: Binding<DiversityPlotSpec>, options: DiversityPlotOptions, isPlotting: Bool = false,
                action: Action? = nil) {
        _spec = spec
        self.options = options
        self.isPlotting = isPlotting
        self.action = action
    }

    // MARK: - Body

    /// The controls that apply to the current plot.
    public var body: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 16) { variables }
                HStack(spacing: 16) { details }
                HStack(spacing: 16) { distributionStyle }
            }
            .padding(10)
            .frame(height: Self.height, alignment: .top)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.height)
        .background(.bar)
    }

    // MARK: - Variables

    /// The pickers for what is plotted, after the button that plots it if there is one.
    @ViewBuilder
    private var variables: some View {
        if let action {
            Button(action.title, systemImage: "play.fill", action: action.perform)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: .command)
                .help(action.help)
                .disabled(isPlotting)
                .fixedSize()
        }
        Picker("Response", selection: $spec.response) {
            ForEach(DiversityType.frequencyStatistics) { Text($0.label).tag($0) }
        }
        .fixedSize()
        Picker("Predictor", selection: $spec.predictor) {
            ForEach(options.predictors) { Text($0.title).tag($0) }
        }
        .fixedSize()
    }

    // MARK: - Details

    /// The pickers that depend on the x-axis.
    @ViewBuilder
    private var details: some View {
        if spec.predictor == .none {
            Picker("Across", selection: $spec.unit) {
                ForEach(options.units) { Text($0.title).tag($0) }
            }
            .fixedSize()
        }
        if spec.usesSample {
            samplePicker
        }
        if spec.usesLocus {
            Picker("Locus", selection: $spec.locus) {
                Text("Mean across loci").tag(String?.none)
                Divider()
                ForEach(options.loci, id: \.self) { Text($0).tag(String?.some($0)) }
            }
            .fixedSize()
        }
    }

    /// The picker for how a distribution is drawn.
    @ViewBuilder
    private var distributionStyle: some View {
        if spec.predictor == .none {
            Picker("Style", selection: $spec.style) {
                ForEach(DiversityPlotSpec.DistributionStyle.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            if spec.style == .histogram {
                Stepper("Bins: \(spec.bins)", value: $spec.bins, in: 2...50)
                    .fixedSize()
            }
        }
    }

    /// The picker for whether individuals are pooled or taken by population.
    private var samplePicker: some View {
        Picker("Sample", selection: $spec.sample) {
            Text("All adults (pooled)").tag(DiversityPlotSpec.Sample.pooled)
            if !options.primaryGroups.isEmpty {
                Text("Mean within \(options.primaryGroupsTitle)").tag(DiversityPlotSpec.Sample.meanWithinGroups)
                Divider()
                ForEach(options.primaryGroups, id: \.name) { group in
                    Text(group.name).tag(DiversityPlotSpec.Sample.group(name: group.name))
                }
            }
        }
        .fixedSize()
    }
}

// MARK: - Previews

#Preview("Adult structure") {
    @Previewable @State var spec = DiversityPlotSpec()
    if let dataset = try? ExampleDataset.arapatPopulations.load() {
        DiversityPlotControls(spec: $spec, options: DiversityPlotOptions(dataset: dataset),
                              action: .init("Run", help: "File this plot as a result") {})
            .frame(width: 800)
    }
}

#Preview("Families, narrow") {
    @Previewable @State var spec = DiversityPlotSpec()
    if let dataset = try? ExampleDataset.cornusFamilies.load() {
        DiversityPlotControls(spec: $spec, options: DiversityPlotOptions(dataset: dataset))
            .frame(width: 480)
    }
}
