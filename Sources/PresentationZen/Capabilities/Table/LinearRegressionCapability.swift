//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LinearRegressionCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Fits a linear model by least squares.
public enum LinearRegressionCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "linear_regression", title: "Linear regression",
        summary: "Fits one numeric column on one or more others by least squares.",
        isNotFor: "Distance matrices, whose values aren’t independent.",
        synonyms: ["linear model", "least squares", "multiple regression"],
        example: "Regress He on latitude and longitude",
        accepts: .table, requirements: [DataRequirement(2, .numericColumns), DataRequirement(3, .rows)],
        parameters: [
            ParameterDescription("response", "The column to explain.", .names(.numericColumns)),
            ParameterDescription("predictors", "The columns that explain it.", .names(.numericColumns),
                                 allowsSeveral: true),
        ])

    /// Fits the model.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The response and predictors.
    ///   - context: The table's name.
    /// - Returns: The coefficients and the fit.
    /// - Throws: A ``RequestProblem`` if the model can't be fitted.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let response = arguments.text("response") ?? "", predictors = arguments.list("predictors") ?? []
        guard !predictors.contains(response) else {
            throw RequestProblem(parameter: "predictors", "“\(response)” is the response, so it can’t be a predictor.")
        }
        let (rows, data) = input.completeRows(of: [response] + predictors)
        let design = Matrix(rows.count, predictors.count + 1, 1.0)
        for i in rows.indices { for j in predictors.indices { design[i, j + 1] = data[i, j + 1] } }
        guard rows.count > predictors.count + 1, let fit = linearModelFit(designMatrix: design,
                                                                          response: data.getCol(c: 0)),
              fit.coefficients.allSatisfy(\.isFinite), fit.ssModel + fit.ssResidual > 0 else {
            throw RequestProblem("The model can’t be fitted: there are \(rows.count.reportText) complete rows for "
                                 + "\(predictors.count + 1) coefficients, or a column is constant or repeats another.")
        }
        let inverse = GeneralizedInverse(design.transpose .* design)
        let residual = fit.ssResidual / Double(fit.dfResidual)
        let errors = fit.coefficients.indices.map { (residual * inverse[$0, $0]).squareRoot() }
        let t = zip(fit.coefficients, errors).map { $0 / $1 }
        let table = ResultTable([
            FigureColumn(name: "term", values: .text(["(intercept)"] + predictors)),
            FigureColumn(name: "estimate", values: .numbers(fit.coefficients)),
            FigureColumn(name: "se", values: .numbers(errors)), FigureColumn(name: "t", values: .numbers(t)),
            FigureColumn(name: "P", values: .numbers(t.map {
                studentTTwoSidedPValue($0, degreesOfFreedom: Double(fit.dfResidual))
            })),
        ], caption: "\(response) on \(predictors.joined(separator: " + ")).")
        let r2 = fit.ssModel / (fit.ssModel + fit.ssResidual)
        let results = "R² = \(ResultTable.text(r2)), residual standard error "
            + "\(ResultTable.text(residual.squareRoot())), F = \(ResultTable.text(fit.fStatistic)) on "
            + "\(predictors.count) and \(fit.dfResidual.reportText) degrees of freedom."
        let methods = "\(response) was regressed on \(predictors.joined(separator: ", ")) by ordinary least squares, "
            + "with the \(rows.count.reportText) of \(input.rowCount.reportText) rows that are complete. P is "
            + "two-sided, from Student’s t with \(fit.dfResidual.reportText) degrees of freedom."
        var blocks: [ResultDocument.Block] = []
        if predictors.count == 1 {
            blocks.append(.plot(ResultPlot(ResultTable([
                FigureColumn(name: predictors[0], role: .x, values: .numbers(data.getCol(c: 1))),
                FigureColumn(name: response, role: .y, values: .numbers(data.getCol(c: 0))),
            ]), form: .scatter, xLabel: predictors[0], yLabel: response,
                                           lines: [PlotLine(intercept: fit.coefficients[0],
                                                            slope: fit.coefficients[1])])))
        }
        blocks.append(.table(table))
        return CapabilityOutput(ResultDocument("Linear regression", blocks, methods: methods, results: results))
    }
}
