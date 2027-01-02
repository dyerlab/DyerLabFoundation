//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestReaderTests.swift
//  DyerlabLanguageTests
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabLanguage
import DyerlabService
import Foundation
import Graph
import PopulationGenetics
import PresentationZen
import Testing

/// What the reader makes of a person's words.
@MainActor
struct RequestReaderTests {

    /// The datasets the requests are about.
    enum Source: Sendable {
        /// Genotypes simulated in gstudio, as in the app's example: Pop01 to Pop25 and L01 to L20.
        case stock
        /// The stock genotypes' population graph.
        case stockGraph
        /// The stock genotypes with every locus on chromosome 7.
        case placed
        /// The package's beetle genotypes, with named populations and loci and larger strata.
        case arapat
        /// The package's cactus graph.
        case lopho
        /// The stock genotypes, decorated with an elevation, a mean temperature, a basin and a numbered zone.
        case decorated
    }

    private static let service = AnalysisService()
    private static var opened: [Source: DatasetRecord] = [:]

    /// Ten individuals from each of the 25 populations of the app's example.
    private func genotypes() throws -> ImportedDataset {
        let url = try #require(Bundle.module.url(forResource: "Fixtures/stock_genotypes", withExtension: "csv"))
        let csv = try String(contentsOf: url, encoding: .utf8)
        return try GenotypeTableLayout(csv: csv).importTable(csv: csv)
    }

    private func record(_ source: Source) async throws -> DatasetRecord {
        if let record = Self.opened[source] { return record }
        let record: DatasetRecord = switch source {
        case .arapat: try await Self.service.open(example: .arapat)
        case .lopho: try await Self.service.open(example: .lopho)
        case .stock:
            await Self.service.add(try genotypes(), name: "Arapat")
        case .decorated:
            await Self.service.add(try decorated(), name: "Arapat")
        case .placed:
            await Self.service.add(try placed(), name: "Arapat")
        case .stockGraph:
            await Self.service.add(try stockGraph(), name: "Arapat popgraph")
        }
        Self.opened[source] = record
        return record
    }

    private func stockGraph() throws -> GraphSnapshot {
        let genotypes = try genotypes()
        return try #require(PopulationGraphBuilder.estimate(from: genotypes)).graph
    }

    private func decorated() throws -> ImportedDataset {
        let genotypes = try genotypes()
        let rows = (1...25).map { index in
            [String(format: "Pop%02d", index), "\(index * 50)", "\(index)", index < 13 ? "Upper Fork" : "Lower",
             "\(index % 3)"]
        }
        let table = try #require(DecorationTable(header: ["Population", "elevation", "mean_temp", "basin", "zone"],
                                                 rows: rows))
        return try genotypes.decorated(with: table).dataset
    }

    private func placed() throws -> ImportedDataset {
        let genotypes = try genotypes()
        let rows = genotypes.matrix.loci.enumerated().map { [$1.name, "chr7", "\(($0 + 1) * 1000)"] }
        let table = try #require(DecorationTable(header: ["locus", "chromosome", "position"], rows: rows))
        return try genotypes.decorated(with: table).dataset
    }

    private func read(_ prompt: String, _ source: Source = .stock, after previous: AnalysisRequest? = nil) async throws
        -> RequestReading {
        RequestReader(dataset: try await record(source), others: [], catalog: Self.service.catalog)
            .read(prompt, previous: previous)
    }

    /// Reads one request, written as its capability and options in order of name.
    private func line(_ prompt: String, _ source: Source = .stock, after previous: AnalysisRequest? = nil) async throws
        -> String {
        guard case .requests(let requests) = try await read(prompt, source, after: previous) else {
            return "\(try await read(prompt, source, after: previous))"
        }
        return requests.map { request in
            let steps = request.steps.map { "after " + Self.text(of: $0) + " " }.joined()
            return steps + Self.text(of: request)
        }.joined(separator: " | ")
    }

    private static func text(of request: AnalysisRequest) -> String {
        ([request.capability] + request.options.sorted { $0.key < $1.key }.map { "\($0.key)=\(text($0.value))" })
            .joined(separator: " ")
    }

    private static func text(_ value: JSONValue) -> String {
        switch value {
        case .string(let text): text
        case .integer(let number): String(number)
        case .number(let number): number == number.rounded() ? String(Int(number)) : String(number)
        case .bool(let flag): String(flag)
        case .array(let items): items.map(text).joined(separator: ",")
        case .null, .object: "?"
        }
    }

    @Test(arguments: [
        ("Estimate heterozygosity among populations for all loci and make a table",
         "genetic_diversity by=population output=table statistics=Ho,He"),
        ("how inbred are my populations?", "genetic_diversity by=population statistics=Fis"),
        ("Plot allelic richness by population", "genetic_diversity by=population output=plot statistics=A"),
        ("effective number of alleles per locus", "genetic_diversity by=locus statistics=Ae"),
        ("He for each locus in each population", "genetic_diversity by=population_and_locus statistics=He"),
        ("does expected heterozygosity change with latitude",
         "genetic_diversity by=latitude output=plot statistics=He"),
        ("observed and expected heterozygosity for all 20 loci", "genetic_diversity statistics=Ho,He"),
        ("He at L01", "genetic_diversity loci=L01 statistics=He"),
        ("Is there significant differentiation? use 500 permutations", "genetic_structure permutations=500"),
        ("Fst among populations please", "genetic_structure statistics=theta"),
        ("Fst per locus", "genetic_structure by=locus statistics=theta"),
        ("Jost's D", "genetic_structure statistics=dest"),
        ("G′st per locus", "genetic_structure by=locus statistics=gst_prime"),
        ("compare populations with an AMOVA, no permutations", "genetic_structure permutations=0"),
        ("theta and Jost's D for each marker", "genetic_structure by=locus statistics=dest,theta"),
        ("test Gst with 99 permutations", "genetic_structure permutations=99 statistics=gst"),
        ("rarefy allelic richness to 10 individuals with 500 draws", "rarefaction draws=500 size=10 statistic=A"),
        ("only keep loci L01, L02 and L05", "select_loci action=keep loci=L01,L02,L05"),
        ("compute Nei's Gst", "genetic_structure statistics=gst"),
        ("Does genetic distance increase with geographic distance? Use Nei's",
         "genetic_isolation against=distance measure=nei"),
        ("does cGD change with latitude", "genetic_isolation against=latitude measure=cgd"),
        ("are populations farther apart more genetically different?", "genetic_isolation"),
        ("Compute Nei's distance between populations", "genetic_distance measure=nei"),
        ("are the loci in HWE", "hardy_weinberg"),
        ("chi square test for hardy weinberg", "hardy_weinberg test=chi_square"),
        ("Find 3 genetic clusters", "admixture clusters=3"),
        ("do a PCA", "genotype_principal_components"),
        ("build a popgraph", "population_graph"),
        ("filter populations where Latitude > 27",
         "filter_populations action=keep comparison=greater_than quantity=latitude value=27"),
        ("lets use all populations with at least 10 individuals",
         "filter_populations action=keep comparison=at_least quantity=individuals value=10"),
        ("remove populations south of 33",
         "filter_populations action=remove comparison=less_than quantity=latitude value=33"),
        ("keep longitude < -81.5",
         "filter_populations action=keep comparison=less_than quantity=longitude value=-81.5"),
        ("take out populations with fewer than 20 samples",
         "filter_populations action=remove comparison=less_than quantity=individuals value=20"),
        ("latitude between 31 and 35",
         """
         after filter_populations action=keep comparison=at_least quantity=latitude value=31 \
         filter_populations action=keep comparison=at_most quantity=latitude value=35
         """),
        ("keep Pop03 and pop01", "select_populations action=keep populations=Pop03,Pop01"),
        ("exclude Pop25", "select_populations action=remove populations=Pop25"),
    ])
    func genotypeRequests(prompt: String, expected: String) async throws {
        #expect(try await line(prompt) == expected)
    }

    /// A condition with an analysis is about that analysis; without one, it asks for a new notebook.
    @Test(arguments: [
        ("Estiamte differentiation among populations whose latitude > 30",
         "after filter_populations action=keep comparison=greater_than quantity=latitude value=30 genetic_structure"),
        ("extract all data where latitude > 30",
         "filter_populations action=keep comparison=greater_than quantity=latitude value=30"),
        ("extract Pop01 and Pop02", "select_populations action=keep populations=Pop01,Pop02"),
        ("He by population where latitude > 33",
         """
         after filter_populations action=keep comparison=greater_than quantity=latitude value=33 \
         genetic_diversity by=population statistics=He
         """),
        ("Jost's D for Pop03 and Pop04",
         """
         after select_populations action=keep populations=Pop03,Pop04 genetic_structure \
         statistics=dest
         """),
        ("Fst without Pop25, no permutations",
         "after select_populations action=remove populations=Pop25 genetic_structure permutations=0 statistics=theta"),
        ("Fst without permutations where latitude > 33",
         """
         after filter_populations action=keep comparison=greater_than quantity=latitude value=33 genetic_structure \
         permutations=0 statistics=theta
         """),
        ("popgraph dropping populations with fewer than 20 samples",
         """
         after filter_populations action=remove comparison=less_than quantity=individuals value=20 \
         population_graph
         """),
        ("Fst using only L01 and L02", "after select_loci action=keep loci=L01,L02 genetic_structure statistics=theta"),
        ("He excluding L01", "after select_loci action=remove loci=L01 genetic_diversity statistics=He"),
        ("PCA for latitude between 31 and 35",
         """
         after filter_populations action=keep comparison=at_least quantity=latitude value=31 after \
         filter_populations action=keep comparison=at_most quantity=latitude value=35 \
         genotype_principal_components
         """),
        ("summarize the populations with latitude > 33",
         """
         after filter_populations action=keep comparison=greater_than quantity=latitude value=33 \
         population_summary
         """),
    ])
    func conditions(prompt: String, expected: String) async throws {
        #expect(try await line(prompt) == expected)
    }

    @Test(arguments: [
        ("He where elevation > 500", Source.decorated, "after filter_populations action=keep comparison=greater_than "
         + "quantity=elevation value=500 genetic_diversity statistics=He"),
        ("extract populations with elevation at least 1,000 m", .decorated,
         "filter_populations action=keep comparison=at_least quantity=elevation value=1000"),
        ("Fst where mean temp is below 10", .decorated, "after filter_populations action=keep comparison=less_than "
         + "quantity=mean_temp value=10 genetic_structure statistics=theta"),
        ("keep zone = 2", .decorated, "filter_populations action=keep comparison=equal_to quantity=zone value=2"),
        ("popgraph where elevation is between 100 and 900", .decorated,
         "after filter_populations action=keep comparison=at_least quantity=elevation value=100 after "
         + "filter_populations action=keep comparison=at_most quantity=elevation value=900 population_graph"),
        ("He where basin is lower", .decorated,
         "after select_groups action=keep grouping=basin groups=Lower genetic_diversity statistics=He"),
        ("He excluding the upper fork basin", .decorated,
         "after select_groups action=remove grouping=basin groups=Upper Fork genetic_diversity statistics=He"),
        ("He where basin is not Lower", .decorated,
         "after select_groups action=remove grouping=basin groups=Lower genetic_diversity statistics=He"),
        ("He where basin is Lower and elevation > 700", .decorated,
         "after select_groups action=keep grouping=basin groups=Lower after filter_populations action=keep "
         + "comparison=greater_than quantity=elevation value=700 genetic_diversity statistics=He"),
        ("Fst among populations where Cluster is SON-B or CBP-C", .arapat,
         "after select_groups action=keep grouping=Cluster groups=CBP-C,SON-B genetic_structure statistics=theta"),
        ("extract the SonB cluster", .arapat, "select_groups action=keep grouping=Cluster groups=SON-B"),
        ("AMOVA grouping by Cluster", .arapat, "genetic_structure level=Cluster"),
        ("Find 3 clusters", .arapat, "admixture clusters=3"),
    ] as [(String, Source, String)])
    func factConditions(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    /// A condition that can't be read is never left out of the analysis in silence.
    @Test(arguments: [
        ("He where elevation is high", Source.decorated), ("does He change with elevation", .decorated),
        ("He where rainfall > 500", .decorated), ("He where rainfall is high", .stock),
        ("density of He by latitude", .stock), ("AMOVA by basin", .decorated),
        ("plot Fst ~ population", .stock), ("box plot of He by population", .stock),
        ("He by basin and population", .decorated),
        ("Fst for populations whose elevation > 500", .stock),
        ("He where basin is Lower or elevation > 700", .decorated), ("node degree where elevation > 5", .stockGraph),
        ("node degree where the elevation is high", .stockGraph),
    ] as [(String, Source)])
    func unreadConditions(prompt: String, source: Source) async throws {
        guard case .refusal = try await read(prompt, source) else {
            Issue.record("\(try await line(prompt, source))")
            return
        }
    }

    /// A statistic is a distribution over the loci unless the words name a partition.
    @Test(arguments: [
        ("Estimate Ae", Source.arapat, "genetic_diversity statistics=Ae"),
        ("plot Ae", .arapat, "genetic_diversity output=plot statistics=Ae"),
        ("density of Ae across all loci", .arapat, "genetic_diversity by=none statistics=Ae"),
        ("Ae across loci", .arapat, "genetic_diversity by=none statistics=Ae"),
        ("Estimate Ae by population", .arapat, "genetic_diversity by=population statistics=Ae"),
        ("Estimate Ae per locus", .arapat, "genetic_diversity by=locus statistics=Ae"),
        ("Estimate Ae by Cluster", .arapat, "genetic_diversity by=Cluster statistics=Ae"),
        ("plot He among species", .arapat, "genetic_diversity by=Species output=plot statistics=He"),
        ("He by basin", .decorated, "genetic_diversity by=basin statistics=He"),
        ("Ae where Cluster is SON-B", .arapat,
         "after select_groups action=keep grouping=Cluster groups=SON-B genetic_diversity statistics=Ae"),
    ] as [(String, Source, String)])
    func partitions(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    /// What follows "~" is the x-axis, and what it is decides the plot.
    @Test(arguments: [
        ("Ae ~ population", Source.stock, "genetic_diversity by=population output=plot statistics=Ae"),
        ("plot Ae ~ Population", .stock, "genetic_diversity by=population output=plot statistics=Ae"),
        ("plot mean Ae ~ population", .stock, "genetic_diversity by=population output=bars statistics=Ae"),
        ("bar plot of Ae by population", .stock, "genetic_diversity by=population output=bars statistics=Ae"),
        ("mean Ae by population", .stock, "genetic_diversity by=population statistics=Ae"),
        ("density of He by population", .stock, "genetic_diversity by=population output=plot statistics=He"),
        ("plot the distribution of Fis across populations", .stock,
         "genetic_diversity by=population output=density statistics=Fis"),
        ("density of He among all the sites", .stock, "genetic_diversity by=population output=density statistics=He"),
        ("violins of the distribution of He across populations", .stock,
         "genetic_diversity by=population output=plot statistics=He"),
        ("Estimate the distribution of Fis", .stock, "genetic_diversity by=none statistics=Fis"),
        ("violin plot of Ho for each site", .stock, "genetic_diversity by=population output=plot statistics=Ho"),
        ("Ae ~ basin", .decorated, "genetic_diversity by=basin output=plot statistics=Ae"),
        ("density of Ae by basin", .decorated, "genetic_diversity by=basin output=plot statistics=Ae"),
        ("Ae ~ Latitude", .stock, "genetic_diversity by=latitude output=plot statistics=Ae"),
        ("plot mean He ~ latitude", .stock, "genetic_diversity by=latitude output=plot statistics=He"),
        ("plot N ~ Population", .stock, "population_summary output=plot"),
        ("N ~ latitude", .stock, "population_summary by=latitude output=plot"),
        ("plot sample size by basin", .decorated, "population_summary by=basin output=plot"),
    ] as [(String, Source, String)])
    func formulas(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    /// One statistic against another, with a point for each locus or population.
    @Test(arguments: [
        ("plot Fis ~ Ho", Source.stock, "genetic_diversity against=Ho output=plot statistics=Fis"),
        ("plot Fis ~ Ho for each locus", .stock, "genetic_diversity against=Ho by=locus output=plot statistics=Fis"),
        ("Ho vs He", .stock, "genetic_diversity against=He output=plot statistics=Ho"),
        ("plot Fis against observed heterozygosity by population", .stock,
         "genetic_diversity against=Ho by=population output=plot statistics=Fis"),
        ("Fis ~ Ho across loci", .stock, "genetic_diversity against=Ho output=plot statistics=Fis"),
        ("Fis ~ Ae by basin", .decorated, "genetic_diversity against=Ae by=basin output=plot statistics=Fis"),
        ("Ae ~ A", .stock, "genetic_diversity against=A output=plot statistics=Ae"),
        ("table of Fis by Ho", .stock, "genetic_diversity against=Ho output=table statistics=Fis"),
        ("show the relationship between Fis and Ho", .stock,
         "genetic_diversity against=Ho output=plot statistics=Fis"),
        ("plot Fis and Ho by locus", .stock, "genetic_diversity by=locus output=plot statistics=Ho,Fis"),
    ] as [(String, Source, String)])
    func relations(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: ["Fis ~ heterozygosity", "density of Fis ~ Ho", "Gst ~ He", "Fis ~ elephant", "Fis ~ Gst",
                      "Gst ~ elephant"])
    func relationsThatCantBePlotted(prompt: String) async throws {
        guard case .refusal = try await read(prompt, .stock) else {
            Issue.record("\(prompt): \(try await read(prompt, .stock))"); return
        }
    }

    @Test func aRelationCanChangeTheLastRequest() async throws {
        let along = AnalysisRequest(capability: "genetic_diversity", options: [
            "statistics": .array([.string("Fis")]), "by": .string("latitude"), "output": .string("plot"),
        ])
        #expect(try await line("now against Ho", after: along)
                == "genetic_diversity against=Ho output=plot statistics=Fis")
        let related = AnalysisRequest(capability: "genetic_diversity", options: [
            "statistics": .array([.string("Fis")]), "against": .string("Ho"), "output": .string("plot"),
        ])
        #expect(try await line("now by latitude", after: related)
                == "genetic_diversity by=latitude output=plot statistics=Fis")
    }

    /// Loci that stand out.
    @Test(arguments: [
        ("identify outlier loci", Source.stock, "outlier_loci"),
        ("which loci are under selection?", .stock, "outlier_loci"),
        ("plot Fst ~ He", .stock, "outlier_loci"), ("Fst vs expected heterozygosity", .stock, "outlier_loci"),
        ("find outliers with FDIST and 20,000 simulations", .stock,
         "outlier_loci methods=island_model simulations=20000"),
        ("outlier loci at FDR 0.01", .stock, "outlier_loci threshold=0.01"),
        ("loci under balancing selection", .stock, "outlier_loci methods=island_model"),
        ("outlier loci by position", .placed, "outlier_loci output=position"),
        ("table of outliers for all loci", .stock, "outlier_loci output=table"),
        ("outlier loci with OutFLANK", .stock, "outlier_loci methods=chi_square"),
        ("find outlier loci but allow the population limit to be 75% of populations genotyped", .stock,
         "outlier_loci populations_genotyped=0.75"),
        ("outlier loci with a minimum of 3 adults and minimum He 0.05", .stock,
         "outlier_loci minimum_adults=3 minimum_he=0.05"),
        ("outliers by OutFLANK and FDIST", .stock, "outlier_loci methods=chi_square,island_model"),
    ] as [(String, Source, String)])
    func outliers(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: ["remove the outlier loci", "outliers with stepwise mutation", "density of outlier loci",
                      "simulate a population"])
    func outliersThatCantBeUsed(prompt: String) async throws {
        guard case .refusal = try await read(prompt, .stock) else {
            Issue.record("\(prompt): \(try await read(prompt, .stock))"); return
        }
    }

    /// The minor allele frequency, and choosing loci by their values.
    @Test(arguments: [
        ("plot MAF by locus", Source.stock, "genetic_diversity by=locus output=plot statistics=MAF"),
        ("distribution of minor allele frequency", .stock, "genetic_diversity by=none statistics=MAF"),
        ("MAF ~ locus position", .placed, "genetic_diversity by=position output=plot statistics=MAF"),
        ("allele frequencies at L01", .stock, "allele_frequencies loci=L01"),
        ("filter loci by MAF > 0.05", .stock,
         "filter_loci action=keep comparison=greater_than quantity=MAF value=0.05"),
        ("keep loci with a minor allele frequency of at least 5%", .stock,
         "filter_loci action=keep comparison=at_least quantity=MAF value=0.05"),
        ("filter out loci with MAF below .01", .stock,
         "filter_loci action=remove comparison=less_than quantity=MAF value=0.01"),
        ("filter loci where theta is between 0.499 and 0.501", .stock,
         "filter_loci action=keep comparison=between quantity=theta upper=0.501 value=0.499"),
        ("remove loci where θ is between 0.499 and 0.501", .stock,
         "filter_loci action=remove comparison=between quantity=theta upper=0.501 value=0.499"),
        ("filter loci where Gst < 1.0", .stock, "filter_loci action=keep comparison=less_than quantity=gst value=1"),
        ("filter loci where theta < 1", .stock, "filter_loci action=keep comparison=less_than quantity=theta value=1"),
        ("filter loci where Phi_ST < 1", .stock,
         "filter_loci action=keep comparison=less_than quantity=phi_st_genotypes value=1"),
        ("filter loci by Ae > 1.105", .stock,
         "filter_loci action=keep comparison=greater_than quantity=Ae value=1.105"),
        ("filter populations where N > 4", .stock,
         "filter_populations action=keep comparison=greater_than quantity=individuals value=4"),
        ("filter samples for populations where N>4", .stock,
         "filter_populations action=keep comparison=greater_than quantity=individuals value=4"),
        ("drop loci with Fst > 0.9", .stock,
         "filter_loci action=remove comparison=greater_than quantity=theta value=0.9"),
        ("theta ~ locus position where MAF > 0.05", .placed,
         "after filter_loci action=keep comparison=greater_than quantity=MAF value=0.05 "
         + "genetic_structure output=position statistics=theta"),
        ("filter loci by MAF > 0.05 and theta < 0.5", .stock,
         "after filter_loci action=keep comparison=greater_than quantity=MAF value=0.05 "
         + "filter_loci action=keep comparison=less_than quantity=theta value=0.5"),
    ] as [(String, Source, String)])
    func lociByTheirValues(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    /// N as what is plotted, and as what a statistic is plotted against.
    @Test(arguments: [
        ("Plot N ~ latitude", Source.stock, "population_summary by=latitude output=plot"),
        ("N ~ longitude", .stock, "population_summary by=longitude output=plot"),
        ("plot number of individuals by latitude", .stock, "population_summary by=latitude output=plot"),
        ("N ~ locus position", .placed, "locus_summary by=position output=plot"),
        ("plot N ~ position", .placed, "locus_summary by=position output=plot"),
        ("number of genotypes along the chromosome", .placed, "locus_summary by=position"),
        ("table of N by locus position", .placed, "locus_summary by=position output=table"),
        ("how many individuals were genotyped at each locus?", .stock, "locus_summary by=locus"),
        ("N ~ contig", .placed, "locus_summary by=contig output=plot"),
        ("N ~ locus", .stock, "locus_summary by=locus output=plot"),
        ("density of N across loci", .stock, "locus_summary by=kind output=plot"),
        ("plot He ~ N", .stock, "genetic_diversity by=sample_size output=plot statistics=He"),
        ("Ae ~ n", .stock, "genetic_diversity by=sample_size output=plot statistics=Ae"),
        ("Plot Fis against sample size", .stock, "genetic_diversity by=sample_size output=plot statistics=Fis"),
        ("mean He ~ N by population", .stock, "genetic_diversity by=sample_size output=plot statistics=He"),
        ("table of Ho by number of individuals", .stock,
         "genetic_diversity by=sample_size output=table statistics=Ho"),
        ("He ~ N at locus L05", .stock, "genetic_diversity by=sample_size loci=L05 output=plot statistics=He"),
        ("He ~ N where latitude > 33", .stock, "after filter_populations action=keep comparison=greater_than "
         + "quantity=latitude value=33 genetic_diversity by=sample_size output=plot statistics=He"),
    ] as [(String, Source, String)])
    func sampleSizes(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: ["Gst ~ N", "N ~ He", "plot He and N by population", "He ~ N by locus", "He ~ N by latitude",
                      "N ~ locus position by population", "violin plot of N ~ locus position", "density of He ~ N",
                      "HWE ~ N"])
    func sampleSizesThatCantBePlotted(prompt: String) async throws {
        guard case .refusal = try await read(prompt, .placed) else {
            Issue.record("\(prompt): \(try await read(prompt, .placed))"); return
        }
    }

    @Test func sampleSizeCanChangeTheLastRequest() async throws {
        let diversity = AnalysisRequest(capability: "genetic_diversity", options: [
            "statistics": .array([.string("Ae")]), "by": .string("population"), "output": .string("plot"),
        ])
        for prompt in ["now against N", "now plot it against N", "now by sample size"] {
            #expect(try await line(prompt, after: diversity)
                    == "genetic_diversity by=sample_size output=plot statistics=Ae", "\(prompt)")
        }
        let counts = AnalysisRequest(capability: "locus_summary", options: [
            "by": .string("position"), "output": .string("plot"),
        ])
        #expect(try await line("now by contig", .placed, after: counts) == "locus_summary by=contig output=plot")
        #expect(try await line("now as a table", .placed, after: counts) == "locus_summary by=position output=table")
    }

    /// Loci by kind, as a density and along their chromosomes.
    @Test(arguments: [
        ("Summarize loci", Source.stock, "locus_summary"), ("summarize the loci", .placed, "locus_summary"),
        ("what kinds of loci are there?", .stock, "locus_summary"), ("how many loci", .stock, "locus_summary"),
        ("how many loci per chromosome", .placed, "locus_summary"), ("loci by chromosome", .placed, "locus_summary"),
        ("Summarize the populations", .stock, "population_summary"),
        ("plot Ae ~ locus position", .placed, "genetic_diversity by=position output=plot statistics=Ae"),
        ("plot He by map position", .placed, "genetic_diversity by=position output=plot statistics=He"),
        ("Ho along the chromosome", .placed, "genetic_diversity by=position statistics=Ho"),
        ("Ho along the contig", .placed, "genetic_diversity by=position statistics=Ho"),
        ("He along contig 7", .placed, "genetic_diversity by=position statistics=He"),
        ("plot Ae ~ scaffold", .placed, "genetic_diversity by=contig output=plot statistics=Ae"),
        ("Ae by contig", .placed, "genetic_diversity by=contig statistics=Ae"),
        ("Ae ~ locus position across contigs", .placed, "genetic_diversity by=position output=plot statistics=Ae"),
        ("Gst ~ contig", .placed, "genetic_structure output=contig statistics=gst"),
        ("loci per contig", .placed, "locus_summary"),
        ("He along chromosome 7", .placed, "genetic_diversity by=position statistics=He"),
        ("Plot density of Gst", .stock, "genetic_structure output=density statistics=gst"),
        ("plot Gst ~ locus position", .placed, "genetic_structure output=position statistics=gst"),
        ("plot Fst along the chromosome", .placed, "genetic_structure output=position statistics=theta"),
        ("density of Fst", .stock, "genetic_structure output=density statistics=theta"),
        ("distribution of Jost's D across loci", .stock, "genetic_structure output=density statistics=dest"),
        ("Compute Gst for each locus", .stock, "genetic_structure by=locus statistics=gst"),
        ("table of Gst for each locus", .stock, "genetic_structure by=locus output=table statistics=gst"),
        ("table of Ae per locus", .stock, "genetic_diversity by=locus output=table statistics=Ae"),
        ("HWE as a table", .stock, "hardy_weinberg table=locus"),
    ] as [(String, Source, String)])
    func lociAsAWhole(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: [
        ("Map populations", Source.stock, "population_map"), ("Create a map of populations", .stock, "population_map"),
        ("show me a map of my sites", .stock, "population_map"),
        ("where are my populations?", .stock, "population_map"),
        ("Map the populations sized by He", .stock, "population_map size=He"),
        ("map of genetic diversity", .stock, "population_map size=He"),
        ("map populations by sample size", .stock, "population_map size=individuals"),
        ("map populations by number of individuals", .stock, "population_map size=individuals"),
        ("map the populations with circles sized by A", .stock, "population_map size=A"),
        ("map populations sized by elevation", .decorated, "population_map size=elevation"),
        ("map populations with node size as mean temp", .decorated, "population_map size=mean_temp"),
        ("map He where elevation > 500", .decorated, "after filter_populations action=keep "
         + "comparison=greater_than quantity=elevation value=500 population_map size=He"),
        ("map Pop01 and Pop02", .stock, "after select_populations action=keep populations=Pop01,Pop02 population_map"),
        ("Draw it on a map", .stockGraph, "graph_map"),
        ("map the network with nodes sized by He", .stockGraph, "graph_map size=He"),
        ("map populations by sample size", .stockGraph, "graph_map size=N"),
        ("plot the population graph in graph space using KK", .stockGraph, "graph_plot"),
        ("Plot the graph", .stockGraph, "graph_plot"), ("plot the population graph", .stockGraph, "graph_plot"),
        ("draw the network with nodes sized by He", .stockGraph, "graph_plot size=He"),
        ("lay the graph out with Kamada-Kawai", .stockGraph, "graph_plot"),
        ("plot the graph, not on a map", .stockGraph, "graph_plot"),
    ] as [(String, Source, String)])
    func maps(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: [
        ("map populations sized by rainfall", Source.stock), ("map Fst", .stock), ("HWE along the chromosome", .placed),
        ("Ae by population along the chromosome", .placed), ("He along chromosome 8", .placed),
        ("map heterozygosity", .stock), ("map populations by basin", .decorated),
        ("map populations where elevation is high", .decorated), ("map the individuals", .stock),
        ("map populations colored by He", .stock), ("draw the map with nodes sized by rainfall", .stockGraph),
    ] as [(String, Source)])
    func unusableMaps(prompt: String, source: Source) async throws {
        guard case .refusal = try await read(prompt, source) else {
            Issue.record("\(try await line(prompt, source))")
            return
        }
    }

    @Test func mapsAreResized() async throws {
        guard case .requests(let first) = try await read("map populations where latitude > 33") else {
            Issue.record("not read"); return
        }
        let step = "after filter_populations action=keep comparison=greater_than quantity=latitude value=33 "
        #expect(try await line("size the nodes by He", after: first.last) == step + "population_map size=He")
        #expect(try await line("now sized by sample size", after: first.last)
                == step + "population_map size=individuals")
        #expect(try await line("rarefy to size 10 by population", after: first.last).contains("rarefaction"))
    }

    @Test func plottedGraphsAreResized() async throws {
        guard case .requests(let first) = try await read("Plot the graph", .stockGraph) else {
            Issue.record("not read"); return
        }
        #expect(try await line("size the nodes by He", .stockGraph, after: first.last) == "graph_plot size=He")
        #expect(try await line("now on a map", .stockGraph, after: first.last) == "graph_map")
    }

    @Test func followUpsKeepTheCondition() async throws {
        guard case .requests(let first) = try await read("He by population where latitude > 33") else {
            Issue.record("not read"); return
        }
        let condition = "after filter_populations action=keep comparison=greater_than quantity=latitude value="
        #expect(try await line("now as a plot", after: first.last)
                == condition + "33 genetic_diversity by=population output=plot statistics=He")
        #expect(try await line("same where latitude > 30", after: first.last)
                == condition + "30 genetic_diversity by=population statistics=He")
    }

    /// Requests written to score language models on the MCP server, after its descriptions were settled.
    @Test(arguments: [
        ("test Fst for significance, 99 perms", Source.arapat, "genetic_structure permutations=99 statistics=theta"),
        ("Is there a cline in allelic richness going north? Give me a figure", .arapat,
         "genetic_diversity by=latitude output=plot statistics=A"),
        ("Jost's D per locus, with a permutation test of 499", .arapat,
         "genetic_structure by=locus permutations=499 statistics=dest"),
        ("AMOVA grouping by Cluster", .arapat, "genetic_structure level=Cluster"),
        ("frequency of each allele at MP20 in every population", .arapat, "allele_frequencies by=population loci=MP20"),
        ("remove the EN locus from the data", .arapat, "select_loci action=remove loci=EN"),
        ("exclude SFr and Mat", .arapat, "select_populations action=remove populations=SFr,Mat"),
        ("compare effective allele numbers after rarefying everyone to 5 individuals", .arapat,
         "rarefaction size=5 statistic=Ae"),
        ("bootstrap the popgraph edges 50 times", .arapat, "edge_support bootstraps=50"),
        ("pairwise PhiST matrix", .arapat, "genetic_distance measure=phi_st"),
        ("how do I get from TS to LaV through the network?", .lopho, "shortest_path from=TS to=LaV"),
        ("which edges look like barriers", .lopho, "edge_contortion"),
        ("does net migration run along latitude? 199 perms",
         .lopho, "source_sink_gradient axis=latitude permutations=199"),
        ("is it isolated by distance", .lopho, "isolation_by_graph_distance"),
    ])
    func evaluationRequests(prompt: String, source: Source, expected: String) async throws {
        #expect(try await line(prompt, source) == expected)
    }

    @Test(arguments: [
        "Make me a neighbor-joining tree", "What is the bootstrap support for K=3 clusters?",
        "so why is Pop03 so low?", "He by population and Fst",
        "He excluding Pop03 at L01", "Fst where latitude > 33 or longitude < -110", "Fst for Pop01 to Pop05",
        "keep Pop01 and Pop99", "keep Pop01 to Pop05", "keep latitude > 33 or latitude < 30",
        "remove latitude > 33 and Pop01", "keep the northern populations",
        "expected heterozygosity of the northern sites", "keep longitude > 81 W",
        "popgraph at alpha 0.01", "He with 99 permutations", "run STRUCTURE with K from 1 to 5",
    ])
    func refusals(prompt: String) async throws {
        guard case .refusal = try await read(prompt) else {
            Issue.record("\(try await line(prompt))")
            return
        }
    }

    @Test func followUpsChangeOnlyWhatTheySay() async throws {
        guard case .requests(let first) = try await read("Estimate heterozygosity per locus") else {
            Issue.record("not read"); return
        }
        #expect(try await line("now as a plot, observed instead of expected", after: first.last)
                == "genetic_diversity by=locus output=plot statistics=Ho")
        #expect(try await read("now as a plot") == .unrecognized)
        // Saved under the name it had before.
        let amova = AnalysisRequest(capability: "amova", options: ["statistic": .string("theta")])
        #expect(try await line("same with 99 permutations", after: amova)
                == "genetic_structure permutations=99 statistics=theta")
    }

    @Test func graphRequests() async throws {
        #expect(try await line("show the network", .stockGraph) == "graph_plot")
        #expect(try await line("how many edges are there", .stockGraph) == "graph_summary")
        #expect(try await line("table of node degree", .stockGraph) == "graph_centrality measures=degree output=table")
        #expect(try await line("List the edges", .stockGraph) == "graph_edges")
        #expect(try await line("which connections are longer than expected", .stockGraph) == "edge_contortion")
        guard case .refusal = try await read("remove Pop01", .stockGraph) else { Issue.record("not refused"); return }
    }

    @Test func unfamiliarWordsAreLeftForTheModel() async throws {
        #expect(try await read("are these groups mating at random") == .unrecognized)
        #expect(try await read("hello") == .unrecognized)
        // The condition alone doesn't make it a request for a new notebook, or a change to the last analysis.
        let question = "are these groups mating at random where latitude > 33"
        #expect(try await read(question) == .unrecognized)
        #expect(try await read(question, after: AnalysisRequest(capability: "amova")) == .unrecognized)
        #expect(try await line("all populations where latitude > 33")
                == "filter_populations action=keep comparison=greater_than quantity=latitude value=33")
    }
}
