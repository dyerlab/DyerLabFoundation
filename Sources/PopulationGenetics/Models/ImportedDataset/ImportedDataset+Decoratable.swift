//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportedDataset+Decoratable.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZen

extension ImportedDataset: Decoratable {

    /// Column headings that say a column names populations.
    private static let populationHeadings: Set<String> = [
        "population", "populations", "pop", "site", "location", "locality", "stratum", "name",
    ]
    /// Column headings of the contig a locus is on.
    private static let contigs: Set<String> = ["chromosome", "chrom", "chr", "contig", "scaffold", "linkagegroup"]
    /// Column headings of a locus's position on its contig.
    private static let positions: Set<String> = ["location", "position", "pos", "bp", "basepair"]

    /// The dataset with a table's facts about its populations, individuals or loci.
    ///
    /// For populations, coordinates go to every individual sampled there and every other column becomes one of
    /// ``attributes``. For individuals only coordinates are used, and for loci only the contig and position.
    ///
    /// - Parameter table: The facts, with a column that names populations, individuals or loci.
    /// - Returns: The dataset, and what was added.
    /// - Throws: A `RequestProblem` if the table names none of them, or its values can't be used.
    public func decorated(with table: DecorationTable) throws -> (dataset: ImportedDataset, report: ResultDocument) {
        // An id that several individuals share says nothing about which is meant.
        let ids = Dictionary(grouping: matrix.individuals, by: \.name).filter { !$0.key.isEmpty && $0.value.count == 1 }
        let subjects = [
            DecorationSubject("populations", names: Set(strata.values.compactMap(\.last?.name)).sorted(),
                              headings: Self.populationHeadings),
            DecorationSubject("individuals", names: ids.keys.sorted(),
                              headings: ["id", "individual", "individuals", "sample", "sampleid"]),
            DecorationSubject("loci", names: matrix.loci.map(\.name), headings: ["locus", "loci", "marker", "snp"]),
        ]
        guard let match = table.match(subjects) else {
            throw RequestProblem("No column of the table has the names of these genotypes’ populations, individuals or "
                                 + "loci, such as “\(subjects[0].names.first ?? matrix.loci.first?.name ?? "")”.")
        }
        return match.subject.title == "loci" ? try placingLoci(match) : try locating(match)
    }

    /// Adds facts about populations or individuals.
    private func locating(_ match: DecorationMatch) throws -> (dataset: ImportedDataset, report: ResultDocument) {
        let isPopulations = match.subject.title == "populations"
        let (latitudes, longitudes) = try match.coordinates()
        let places = [match.column(DecorationMatch.latitudes), match.column(DecorationMatch.longitudes)]
            .compactMap(\.self)
        var result = self, added: [String] = [], replaced: [String] = []
        var skipped: [(column: String, reason: String)] = []
        if !latitudes.isEmpty {
            var individuals = matrix.individuals, hadCoordinates = false
            for index in individuals.indices {
                let individual = individuals[index]
                let name = isPopulations ? strata[individual.id]?.last?.name ?? "" : individual.name
                guard let latitude = latitudes[name] else { continue }
                hadCoordinates = hadCoordinates || individual.latitude != nil
                individuals[index].latitude = latitude
                individuals[index].longitude = longitudes[name]
            }
            result.matrix = GenotypeMatrix(individuals: individuals, loci: matrix.loci, columns: matrix.columns)
            added += places
            if hadCoordinates { replaced += places }
        }
        for column in match.columns where !places.contains(column) {
            guard isPopulations else {
                skipped.append((column, "only coordinates are kept for individuals"))
                continue
            }
            guard let values = match.values(column) else {
                skipped.append((column, "it is empty, or rows for the same population disagree"))
                continue
            }
            added.append(column)
            if attributes.values.contains(where: { $0.numbers[column] != nil || $0.text[column] != nil }) {
                replaced.append(column)
            }
            result.setAttribute(column, to: values)
        }
        let table = isPopulations ? result.attributeTable(latitudes, longitudes, names: match.subject.names) : nil
        return (result, try match.report(added: added, replaced: replaced, skipped: skipped, table: table, notes: [
            .result("The genotypes are unchanged. Results and graphs made before this don’t have what was added."),
        ]))
    }

    /// Gives populations a fact, replacing any of the same name.
    ///
    /// - Parameters:
    ///   - name: The fact's name.
    ///   - values: Its values, by population.
    package mutating func setAttribute(_ name: String, to values: DecorationMatch.Values) {
        switch values {
        case .numbers(let numbers):
            for (population, number) in numbers {
                attributes[population, default: StratumAttributes()].numbers[name] = number
                attributes[population]?.text[name] = nil
            }
        case .text(let texts):
            for (population, text) in texts {
                attributes[population, default: StratumAttributes()].text[name] = text
                attributes[population]?.numbers[name] = nil
            }
        }
    }

    /// A table of everything the populations were given: coordinates, then the other facts.
    private func attributeTable(_ latitudes: [String: Double], _ longitudes: [String: Double],
                                names: [String]) -> ResultTable {
        var columns = [FigureColumn(name: "population", values: .text(names))]
        if !latitudes.isEmpty {
            columns += [FigureColumn(name: "latitude", values: .numbers(names.map { latitudes[$0] })),
                        FigureColumn(name: "longitude", values: .numbers(names.map { longitudes[$0] }))]
        }
        return ResultTable(columns + attributeColumns(for: names), caption: "What the populations were given.")
    }

    /// The populations' attributes, as columns in order of name.
    ///
    /// - Parameter names: The populations, one for each row.
    /// - Returns: The columns of text, then those of numbers.
    public func attributeColumns(for names: [String]) -> [FigureColumn] {
        let texts = Set(attributes.values.flatMap(\.text.keys)).sorted()
        let numbers = Set(attributes.values.flatMap(\.numbers.keys)).sorted()
        return texts.map { key in FigureColumn(name: key, values: .text(names.map { attributes[$0]?.text[key] })) }
            + numbers.map { key in
                FigureColumn(name: key, values: .numbers(names.map { attributes[$0]?.numbers[key] }))
            }
    }

    /// Puts loci on contigs.
    private func placingLoci(_ match: DecorationMatch) throws -> (dataset: ImportedDataset, report: ResultDocument) {
        let contig = match.column(Self.contigs), position = match.column(Self.positions)
        var contigs: [String: String] = [:], positions: [String: UInt] = [:]
        switch contig.flatMap(match.values) {
        case .text(let texts): contigs = texts
        case .numbers(let numbers):
            // A contig's name is kept, so it is written the same way in every region.
            let plain = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en_US")).grouping(.never)
            contigs = numbers.mapValues(plain.format)
        case nil: break
        }
        if let position {
            guard case .numbers(let numbers) = match.values(position) else {
                throw RequestProblem("“\(position)” must be whole numbers of bases. Nothing was changed.")
            }
            positions = numbers.compactMapValues { UInt(exactly: $0) }
            guard positions.count == numbers.count else {
                throw RequestProblem("“\(position)” must be whole numbers of bases. Nothing was changed.")
            }
        }
        var loci = matrix.loci
        let had = (loci.contains { !$0.contig.isEmpty }, loci.contains { $0.location > 0 })
        for index in loci.indices {
            loci[index].contig = contigs[loci[index].name] ?? loci[index].contig
            loci[index].location = positions[loci[index].name] ?? loci[index].location
        }
        var result = self
        result.matrix = GenotypeMatrix(individuals: matrix.individuals, loci: loci, columns: matrix.columns)
        let used = [contigs.isEmpty ? nil : contig, positions.isEmpty ? nil : position].compactMap(\.self)
        let replaced = [had.0 && !contigs.isEmpty ? contig : nil, had.1 && !positions.isEmpty ? position : nil]
        let skipped = match.columns.filter { !used.contains($0) }.map {
            (column: $0, reason: "only a contig and a position are kept for loci")
        }
        return (result, try match.report(added: used, replaced: replaced.compactMap(\.self), skipped: skipped,
                                         notes: [.result("The genotypes, and the order of the loci, are unchanged.")]))
    }
}
