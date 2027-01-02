//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FilterLociCapability.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

/// Keeps or removes loci by what their genotypes are like.
public enum FilterLociCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "filter_loci", title: "Filter loci",
        summary: "Makes a new dataset by keeping or removing the loci that meet one condition on minor allele "
            + "frequency (MAF), Ae, heterozygosity or another diversity statistic, or on θ (Fst), Gst or other "
            + "differentiation. For two conditions, filter the new dataset again.",
        isNotFor: "Loci chosen by name: use select_loci. Seeing the values first: use genetic_diversity (MAF, Ae, He) "
            + "or genetic_structure (θ, Gst) by locus.",
        synonyms: ["MAF filter", "remove rare alleles", "drop monomorphic loci", "subset markers"],
        example: "Filter loci by MAF > 0.05", accepts: .genotypes, requirements: [DataRequirement(2, .loci)],
        parameters: [
            ParameterDescription("action",
                                 "What happens to the loci that meet the condition. “Filter by MAF > 0.05” is "
                                 + "keep; “filter out” is remove.", .choice([
                ParameterChoice("keep", "Keep them and remove the rest", synonyms: ["only", "include", "filter"]),
                ParameterChoice("remove", "Remove them and keep the rest",
                                synonyms: ["drop", "exclude", "discard", "filter out"]),
            ])),
            ParameterDescription("quantity",
                                 "What the condition is on, from all adults. MAF is the usual choice; Ae uses every "
                                 + "allele, and a MAF of 0.05 at a locus with two is an Ae of 1.105.",
                                 .choice(DiversityType.capabilityChoices + [
                ParameterChoice("theta", "Weir & Cockerham’s θ among populations", synonyms: ["Fst", "θ"]),
                ParameterChoice("phi_st_genotypes", "Φ_ST from genotypes (Smouse & Peakall 1999)",
                                synonyms: ["phi_st", "PhiST", "Phi", "ΦST", "Φ_ST"]),
                ParameterChoice("phi_st_gene_copies", "Φ_ST from gene copies"),
                ParameterChoice("gst", "Gst (Nei 1973)", synonyms: ["Nei's Gst"]),
                ParameterChoice("gst_prime", "G′st (Hedrick 2005)", synonyms: ["G'st", "G′st"]),
                ParameterChoice("dest", "Dest (Jost 2008)", synonyms: ["Jost's D"]),
            ])),
            ParameterDescription("comparison", "How the quantity compares with the value.", .choice([
                ParameterChoice("greater_than", "Greater than", synonyms: [">", "above", "over"]),
                ParameterChoice("at_least", "At least", synonyms: [">=", "≥"]),
                ParameterChoice("less_than", "Less than", synonyms: ["<", "below", "under"]),
                ParameterChoice("at_most", "At most", synonyms: ["<=", "≤"]),
                ParameterChoice("between", "From value to upper, including both", synonyms: ["from", "range"]),
            ])),
            ParameterDescription("value", "The value, or the lower end of a range.",
                                 .number(-.greatestFiniteMagnitude ... .greatestFiniteMagnitude)),
            ParameterDescription("upper", "The upper end of a range, for between only.",
                                 .number(-.greatestFiniteMagnitude ... .greatestFiniteMagnitude),
                                 whenOmitted: .means("not used")),
            .level,
        ], makes: .genotypes)

    /// Filters the loci.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: The condition.
    ///   - context: The dataset's name.
    /// - Returns: The new dataset.
    /// - Throws: A `RequestProblem` if the range has no upper end, or every locus or none would be left.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let quantity = arguments.text("quantity") ?? "MAF", comparison = arguments.text("comparison") ?? ""
        let limit = arguments.number("value") ?? 0, removes = arguments.text("action") == "remove"
        var condition = "\(quantity) \(comparison.replacingOccurrences(of: "_", with: " ")) "
            + ParameterValue.number(limit).description
        var range = limit...limit
        if comparison == "between" {
            guard let upper = arguments.number("upper") else {
                throw RequestProblem(parameter: "upper", "Between needs both ends of the range: value and upper.")
            }
            range = min(limit, upper)...max(limit, upper)
            condition = "\(quantity) between \(ParameterValue.number(range.lowerBound).description) and "
                + ParameterValue.number(range.upperBound).description
        }
        let values = try values(of: quantity, in: input, level: arguments.level(in: input))
        let meets = values.map { value -> Bool in
            guard let value else { return false }
            return switch comparison {
            case "greater_than": value > limit
            case "at_least": value >= limit
            case "less_than": value < limit
            case "at_most": value <= limit
            default: range.contains(value)
            }
        }
        let kept = meets.indices.filter { meets[$0] != removes },
            count = meets.count, unknown = values.count { $0 == nil }
        guard !kept.isEmpty, kept.count < count else {
            throw RequestProblem("\(kept.isEmpty ? "No" : "Every") locus would be left, so no dataset was made: "
                                 + "\(meets.count { $0 }.reportText) of \(count.reportText) loci have \(condition).")
        }
        let words = "\(removes ? "without" : "only") loci with \(condition)"
        return CapabilityOutput(ResultDocument("New dataset", [
            .text("\(kept.count.reportText) of \(count.reportText) loci kept: \(words)."),
        ], notes: (unknown == 0 ? [] : [
            .result("\(unknown.reportText) \(unknown == 1 ? "locus has" : "loci have") no \(quantity), so "
                    + "\(unknown == 1 ? "it was" : "they were") \(removes ? "kept" : "removed")."),
        ]) + (quantity == "MAF" ? [input.minorAlleleNote()].compactMap(\.self) : [])),
        dataset: DerivedDataset(name: "\(context.datasetName): \(words)", content: input.subset(loci: kept)))
    }

    /// Each locus's value, computed as the plots of it are; `nil` where there is none.
    private static func values(of quantity: String, in input: ImportedDataset, level: String) throws -> [Double?] {
        if let type = DiversityType(rawValue: quantity) {
            return DiversityPlotCalculator(dataset: input, options: DiversityPlotOptions(dataset: input),
                                           response: type)
                .locusValues(sample: .pooled).map(\.value)
        }
        let column = GeneticStructureCapability.column(quantity)
        let spec = StructureSpec(table: .perLocus, columns: [column], heterozygosity: .neiChesser, level: level)
        guard let analysis = StructureAnalysis(spec: spec, dataset: input) else {
            throw RequestProblem(parameter: "quantity",
                                 "\(column.header) can’t be estimated from these genotypes. It takes two or more "
                                 + "populations.")
        }
        var workspace = analysis.data.makeWorkspace()
        return analysis.data.components(partition: analysis.data.partition, workspace: &workspace).map { components in
            components.map { $0.value(column) }.flatMap { $0.isFinite ? $0 : nil }
        }
    }
}
