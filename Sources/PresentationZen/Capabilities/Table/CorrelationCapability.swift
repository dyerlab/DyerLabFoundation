//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CorrelationCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Correlates pairs of columns.
public enum CorrelationCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "correlation", title: "Correlation",
        summary: "Correlates every pair of the chosen numeric columns, with a two-sided test.",
        isNotFor: "Distance matrices, whose values aren’t independent.",
        synonyms: ["Pearson", "Spearman", "association between columns"],
        example: "Is latitude correlated with He?",
        accepts: .table, requirements: [DataRequirement(2, .numericColumns), DataRequirement(3, .rows)],
        parameters: [
            ParameterDescription("columns", "Two or more columns to correlate.", .names(.numericColumns),
                                 allowsSeveral: true),
            ParameterDescription("method", "The coefficient.", .choice([
                ParameterChoice("pearson", "Pearson", synonyms: ["linear", "r"]),
                ParameterChoice("spearman", "Spearman", synonyms: ["rank", "rho"]),
            ]), whenOmitted: .uses(.text("pearson"))),
        ])

    /// Correlates the columns.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The columns and coefficient.
    ///   - context: The table's name.
    /// - Returns: A table with a row per pair.
    /// - Throws: A ``RequestProblem`` with fewer than two columns.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let names = arguments.list("columns") ?? []
        guard names.count >= 2 else { throw RequestProblem(parameter: "columns", "Give at least two columns.") }
        let method = CorrelationMethod(rawValue: arguments.text("method") ?? "") ?? .pearson
        var pairs: [(String, String, n: Double, r: Double?, p: Double?)] = []
        for (i, first) in names.enumerated() {
            for second in names[(i + 1)...] {
                let (rows, matrix) = input.completeRows(of: [first, second])
                let r = rows.count < 3 ? .nan : method.correlation(matrix.getCol(c: 0), matrix.getCol(c: 1))
                let df = Double(rows.count - 2)
                let t = abs(r) < 1 ? r * (df / (1 - r * r)).squareRoot() : .infinity
                pairs.append((first, second, Double(rows.count), r.isNaN ? nil : r, r.isNaN ? nil
                              : (t.isInfinite ? 0 : studentTTwoSidedPValue(t, degreesOfFreedom: df))))
            }
        }
        let table = ResultTable([
            FigureColumn(name: "x", values: .text(pairs.map(\.0))),
            FigureColumn(name: "y", values: .text(pairs.map(\.1))),
            FigureColumn(name: "n", values: .numbers(pairs.map(\.n))),
            FigureColumn(name: method == .pearson ? "r" : "rho", values: .numbers(pairs.map(\.r))),
            FigureColumn(name: "P", values: .numbers(pairs.map(\.p))),
        ], caption: "\(method.displayName) correlation of each pair of columns; n is the number of rows with both.")
        let methods = "\(method.displayName) correlation was computed for each pair of columns, over the rows complete "
            + "for both. P is two-sided, from Student’s t with n − 2 degrees of freedom"
            + (method == .spearman ? ", an approximation for ranks" : "")
            + (pairs.count > 1 ? ", and isn’t adjusted for the \(pairs.count.reportText) pairs." : ".")
        return CapabilityOutput(ResultDocument("Correlation", [.table(table)], methods: methods,
                                               results: results(pairs, symbol: method == .pearson ? "r" : "rho")))
    }

    /// What was found: the one correlation, or how many are unlikely by chance and which is strongest.
    private static func results(_ pairs: [(String, String, n: Double, r: Double?, p: Double?)], symbol: String)
        -> String {
        guard let best = pairs.filter({ $0.r != nil }).max(by: { abs($0.r ?? 0) < abs($1.r ?? 0) }),
              let r = best.r else {
            return "No correlation is defined, because a column doesn’t vary or too few rows are complete."
        }
        let value = "\(symbol) = \(AnalysisReport.number(r)) (\(AnalysisReport.pValue(best.p)), n = "
            + "\(Int(best.n).reportText))"
        guard pairs.count > 1 else { return "For \(best.0) and \(best.1), \(value)." }
        let small = pairs.count { ($0.p ?? 1) < 0.05 }
        return "\(small.reportText) of \(pairs.count.reportText) pairs have P < 0.05. The strongest correlation is of "
            + "\(best.0) and \(best.1), \(value)."
    }
}
