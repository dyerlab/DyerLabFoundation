//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotColumnsCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Plots columns of a table.
public enum PlotColumnsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "plot_columns", title: "Column plot",
        summary: "Draws a histogram, density, bar chart or scatter of a table’s columns.",
        synonyms: ["chart", "graph the data", "distribution"], example: "Scatter He against latitude",
        accepts: .table, requirements: [DataRequirement(1, .numericColumns), DataRequirement(1, .rows)],
        parameters: [
            ParameterDescription("form", "The kind of plot. A histogram or density needs only y.", .choice([
                ParameterChoice("histogram", "Histogram", synonyms: ["distribution"]),
                ParameterChoice("density", "Density", synonyms: ["smoothed distribution"]),
                ParameterChoice("bars", "Bar chart", synonyms: ["bar", "bar graph", "columns"]),
                ParameterChoice("scatter", "Scatter", synonyms: ["points", "scatterplot"]),
            ])),
            ParameterDescription("y", "The column of values.", .names(.numericColumns)),
            ParameterDescription("x", "The column to plot against: numbers for a scatter, names for bars.",
                                 .names(.columns), whenOmitted: .means("none")),
        ])

    /// Draws the plot.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The form and columns.
    ///   - context: The table's name.
    /// - Returns: A plot.
    /// - Throws: A ``RequestProblem`` if the form needs another column.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let y = arguments.text("y") ?? "", x = arguments.text("x"), name = arguments.text("form") ?? ""
        let values = input.numbers(y)
        func document(_ columns: [FigureColumn], _ form: PlotForm, x: String, y: String) -> CapabilityOutput {
            let plot = ResultPlot(ResultTable(columns), form: form, xLabel: x, yLabel: y)
            return CapabilityOutput(ResultDocument(context.datasetName, [.plot(plot)]))
        }
        switch name {
        case "histogram", "density":
            guard x == nil else { throw RequestProblem(parameter: "x", "A \(name) shows one column, so leave out x.") }
            let column = FigureColumn(name: y, role: .x, values: .numbers(values.filter { $0?.isFinite ?? false }))
            return document([column], name == "density" ? .density : .histogram(bins: 20), x: y,
                            y: name == "density" ? "Density" : "Count")
        case "scatter":
            guard let x, x != y, input.profile.names[.numericColumns]?.contains(x) ?? false else {
                throw RequestProblem(parameter: "x", "A scatter needs another numeric column for x.")
            }
            return document([FigureColumn(name: x, role: .x, values: .numbers(input.numbers(x))),
                             FigureColumn(name: y, role: .y, values: .numbers(values))], .scatter, x: x, y: y)
        default:
            guard let x, case .text(let names) = input.columns.first(where: { $0.name == x })?.values else {
                throw RequestProblem(parameter: "x", "A bar chart needs a text column for x.")
            }
            return document([FigureColumn(name: x, role: .x, values: .text(names)),
                             FigureColumn(name: y, role: .y, values: .numbers(values))], .bars, x: x, y: y)
        }
    }
}
