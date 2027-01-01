//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphBuilder+Decorating.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph

extension PopulationGraphBuilder {

    /// The diversity statistics a node carries: each stratum's mean over the loci it has genotypes for.
    static let nodeStatistics: [DiversityType] = [.A, .Ae, .Ho, .He, .Fis]

    /// A graph whose nodes carry what the genotypes say about their strata, so that it can be analysed without them.
    ///
    /// Each node gets its adults' number as `N`, their diversity (``DiversityType/A``, `Ae`, `Ho`, `He` and `Fis`), and
    /// the strata it is nested in, by level, besides anything its population was decorated with. Its coordinates are
    /// already its adults' mean. A pollen pool's node gets only the number of offspring, because its alleles aren't an
    /// adult population's.
    ///
    /// - Parameters:
    ///   - graph: The graph, estimated from the same genotypes and level.
    ///   - dataset: The genotypes.
    ///   - level: The strata level whose strata are nodes, or `nil` for the innermost.
    /// - Returns: The graph with the values as node attributes.
    public static func decorated(_ graph: PopulationGraphDataset, from dataset: ImportedDataset,
                                 level: String? = nil) -> GraphSnapshot {
        var result = graph.graph
        if level == pollenPoolLevel {
            let sizes = Dictionary(dataset.familiesWithOffspring.map { ($0.id, $0.offspring.count) }) {
                first, _ in first
            }
            for index in result.nodes.indices {
                result.nodes[index].continuousAttributes["N"] = sizes[result.nodes[index].name].map(Double.init)
            }
            return result
        }
        let members = Dictionary(grouping: dataset.adultOrdinals) { name(at: $0, level: level, in: dataset) }
        let isInnermost = level == nil || dataset.strata.values.contains { $0.last?.level == level }
        for index in result.nodes.indices {
            let node = result.nodes[index]
            if isInnermost, let attributes = dataset.attributes[node.name] {
                result.nodes[index].continuousAttributes.merge(attributes.numbers) { $1 }
                result.nodes[index].categoricalAttributes.merge(attributes.text) { $1 }
            }
            let ordinals = members[node.name] ?? []
            var sums = [Double](repeating: 0, count: nodeStatistics.count), counts = sums
            for locus in 0..<dataset.matrix.locusCount {
                let frequencies = dataset.matrix.frequencies(atLocus: locus, over: ordinals)
                for (position, statistic) in nodeStatistics.enumerated() {
                    guard let value = statistic.value(of: frequencies) else { continue }
                    sums[position] += value
                    counts[position] += 1
                }
            }
            result.nodes[index].continuousAttributes["N"] = Double(ordinals.count)
            for (position, statistic) in nodeStatistics.enumerated() {
                let mean = sums[position] / counts[position]
                if mean.isFinite { result.nodes[index].continuousAttributes[statistic.rawValue] = mean }
            }
            for stratum in (graph.nodeStrata[node.id] ?? []).dropLast() {
                result.nodes[index].categoricalAttributes[stratum.level] = stratum.name
            }
        }
        return result
    }
}
