//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestReader.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabService
import PresentationZen

/// Turns the user's words into requests for the service, by the terms people use for its capabilities.
///
/// It refuses what it can't use rather than guess, because a request that ignores part of the words answers a
/// different question. Whether the dataset can take a request, and whether its options are allowed, is the service's
/// to say.
public struct RequestReader: Sendable {
    /// The dataset the words are about.
    public let dataset: DatasetRecord
    /// The other datasets in the library, which the words can name.
    public let others: [OtherDataset]
    /// What the service can do.
    public let catalog: CapabilityCatalog

    /// Creates a reader.
    ///
    /// - Parameters:
    ///   - dataset: The dataset the words are about.
    ///   - others: The other datasets the words can name (default none).
    ///   - catalog: What the service can do.
    public init(dataset: DatasetRecord, others: [OtherDataset] = [], catalog: CapabilityCatalog) {
        self.dataset = dataset
        self.others = others
        self.catalog = catalog
    }

    /// Analyses that nothing here does.
    private static let unavailable = UnavailableAnalysis.standard.compactMap(\.terms).joined(separator: "|")
    /// Words that ask for some of the data.
    private static let selectionTerms = #"\bkeep\b|\bonly\b|\buse\b|\bfilter|\bsubset|\bselect\b|\bextract|\bpull\b"#
    /// Words that change the last request instead of making another.
    private static let revisionTerms = #"\bnow\b|\bsame\b|\binstead\b|\bagain\b"#

    // MARK: - Reading

    /// Reads a request.
    ///
    /// - Parameters:
    ///   - prompt: The user's words.
    ///   - previous: The last request carried out on the dataset, which "now as a plot" changes.
    /// - Returns: The requests, a refusal, or `.unrecognized`.
    public func read(_ prompt: String, previous: AnalysisRequest? = nil) -> RequestReading {
        // A saved request may use a capability's earlier name.
        let previous = previous.map { request in
            let (id, options) = catalog.current(request.capability, request.options)
            return AnalysisRequest(capability: id, options: options, steps: request.steps)
        }
        var text = RequestWords(prompt)
        // In "Ae ~ population", what follows is the x-axis.
        _ = text.take(#"~\s*(?=[a-z])"#, leaving: " plot by ")
        if text.contains(#"\bwhy\b|\bexplain|\binterpret|what does (?:this|that|it) mean"#) {
            return .refusal("This runs analyses and shows their output; it doesn’t interpret results.")
        }
        let isGenotypes = dataset.profile.kind == .genotypes
        var conditions: [RequestCondition] = []
        var names: [DatasetFact: [String]] = [:]
        let other = takeOther(from: &text)
        if isGenotypes {
            switch text.takeConditions(in: dataset.profile) {
            case .success(let found): conditions = found
            case .failure(let problem): return .refusal(problem.message)
            }
            names[.strataLevels] = takeLevel(from: &text)
            names[.populationGroupings] = text.takeGrouping(dataset.profile.names[.populationGroupings] ?? [])
        }
        // One contig is all there is, so naming it chooses nothing.
        if let contigs = dataset.profile.names[.contigs], contigs.count == 1 {
            text.takeContig(contigs[0])
        }
        for fact in [DatasetFact.populations, .loci, .nodes, .columns] {
            names[fact] = text.takeNames(dataset.profile.names[fact] ?? [])
        }
        names[.numericColumns] = names[.columns]
        // "Sized by He" after a map changes the map.
        let isSizing = text.contains(RequestTerms.sizing)
            && previous.map { catalog[id: $0.capability]?.hasSizes == true } == true
        // A graph is also drawn without a map, and its nodes sized the same way.
        let isMap = isSizing || text.contains(RequestTerms.map)
            || dataset.profile.kind == .graph && text.contains(RequestTerms.sizing)
        if isMap {
            if let problem = unusableMap(text) { return .refusal(problem) }
            let fact: DatasetFact = isGenotypes ? .populationNumbers : .nodeNumbers
            names[fact] = text.takeFacts(dataset.profile.names[fact] ?? [])
        }
        if let problem = unreadCondition(conditions, names, in: text) { return .refusal(problem) }
        if let term = text.firstMatch(Self.unavailable) { return .refusal("“\(term)” isn’t available "
            + "here yet.") }

        if isGenotypes, let region = text.firstMatch(#"\b(?:north|south|east|west)ern\b"#) {
            return .refusal("Say where “\(region)” begins, such as “where latitude > 33”.")
        }

        text.names = names
        let (found, strength) = isSizing ? (previous.map { [$0.capability] } ?? [], RequestCue.Strength.named)
            : capabilities(in: text)
        var steps: [AnalysisRequest] = []
        if isGenotypes {
            let isRevision = previous != nil && text.contains(Self.revisionTerms)
            // Words that only choose make a new notebook; with an analysis, they choose what it is about.
            let isChoosing = text.contains(Self.selectionTerms) || text.contains(RequestTerms.exclusion)
            let isAnalysis = !found.isEmpty && (!isChoosing || strength.map { $0 > .vague } == true) || isRevision
            if !isAnalysis {
                // A question that isn't understood mustn't become a notebook because of its condition.
                if !conditions.isEmpty, !isChoosing, text.hasUnfamiliarWords { return .unrecognized }
                if let selection = selection(conditions, names, among: found, in: text) { return selection }
            } else {
                switch limits(conditions, &names, on: found.first ?? previous?.capability, in: text) {
                case .success(let found): steps = found
                case .failure(let problem): return .refusal(problem.message)
                }
            }
        }
        if found.count > 1 {
            return .refusal("That names more than one analysis (\(titles(found))). Ask for one at a time.")
        }
        if let previous, found.isEmpty
                   || (found == [previous.capability] && (isSizing || text.contains(Self.revisionTerms))),
           let revised = request(previous.capability, names, other, steps, in: text, changing: previous) {
            return revised
        }
        if let id = found.first { return request(id, names, other, steps, in: text) ?? .unrecognized }
        if dataset.profile.kind == .graph {
            if text.contains(#"\bfilter|\bsubset|\bkeep\b|"# + RequestTerms.exclusion) {
                return .refusal("Dropping nodes changes a population graph’s other edges. Filter the "
                    + "genotypes instead, "
                                + "then estimate a new graph from them.")
            }
        }
        if let id = catalog.named(in: text, for: dataset.profile.kind, asLastResort: true).ids.first {
            return request(id, names, other, steps, in: text) ?? .unrecognized
        }
        return .unrecognized
    }

    /// The titles of some analyses, with commas.
    private func titles(_ ids: [String]) -> String {
        ids.compactMap { catalog[id: $0]?.description.title }.joined(separator: ", ")
    }

    // MARK: - Capabilities

    /// The capabilities the words name: the dataset's own kind first, then others the service will explain it can't do.
    private func capabilities(in text: RequestWords) -> (ids: [String], strength: RequestCue.Strength?) {
        let kinds = [dataset.profile.kind] + [DatasetKind.genotypes, .graph].filter { $0 != dataset.profile.kind }
        for kind in kinds {
            var found = catalog.named(in: text, for: kind)
            // "Plot the network" on a graph mustn't be read as estimating one, nor its map as the genotypes'.
            if dataset.profile.kind == .graph {
                found.ids.removeAll { ["population_graph", "population_map"].contains($0) }
            }
            // What another kind of dataset is asked for is explained, however vague the words.
            if !found.ids.isEmpty { return kind == dataset.profile.kind ? found : (found.ids, .named) }
        }
        return ([], nil)
    }

    /// Settles what the words say about one capability, passing it on unless part of them went unused.
    ///
    /// - Returns: The request; or `nil` if `previous` is given and the words don't change it.
    private func request(_ id: String, _ names: [DatasetFact: [String]], _ other: OtherDataset?,
                         _ steps: [AnalysisRequest], in words: RequestWords,
                         changing previous: AnalysisRequest? = nil) -> RequestReading? {
        guard let capability = catalog[id: id] else { return nil }
        let description = capability.description
        let takes = description.parameters.compactMap { parameter -> DatasetFact? in
            switch parameter.values {
            case .names(let fact), .choiceOrName(_, let fact): fact
            default: nil
            }
        }
        var text = words, names = names
        if takes.contains(.populationGroupings), let level = names[.strataLevels], !level.isEmpty {
            // The larger strata are groupings too.
            names[.populationGroupings] = level + (names[.populationGroupings] ?? [])
            names[.strataLevels] = []
        }
        if let grouping = names[.populationGroupings]?.first, !takes.contains(.populationGroupings) {
            return .refusal("\(description.title) can’t be done by \(grouping) yet.")
        }
        text.names = names
        let options = capability.options(from: &text, profile: dataset.profile, other: other)
        var kept = previous?.options ?? [:]
        // "Now by latitude" replaces "against Ho", and the other way around.
        let pointless = ["position", "contig", "population_and_locus", "latitude", "longitude", "sample_size"]
            .map(JSONValue.string)
        if options["against"] != nil, kept["by"].map(pointless.contains) == true { kept["by"] = nil }
        if options["against"] == nil, options["by"].map(pointless.contains) == true { kept["against"] = nil }
        if let previous {
            let revised = kept.merging(options) { $1 }
            guard revised != previous.options || !steps.isEmpty && steps != previous.steps else { return nil }
        }
        if capability.hasSizes, options["size"] == nil,
           text.contains(RequestTerms.sizing + #"|\bby (?!(?:the |each |my )*(?:pop|site|locat|coord|lat|lon))"#) {
            return .refusal("I couldn’t tell what to size the circles by. "
                            + "It can be \(mapSizes.joined(separator: ", ")).")
        }
        if case .array(let parts)? = options["by"] {
            return .refusal("Use one partition at a time: \(parts.map(Self.words).joined(separator: " or ")).")
        }
        if case .array(let parts)? = options["size"] {
            return .refusal("A map’s circles can show one number at a time: "
                + "\(parts.map(Self.words).joined(separator: " or ")).")
        }
        if case .array(let parts)? = options["against"] {
            return .refusal("The x-axis shows one statistic at a time: "
                            + "\(parts.map(Self.words).joined(separator: " or ")).")
        }
        if let problem = problem(capability, options, text) { return .refusal(problem) }
        // Each kind of dataset names its own things, so names the capability can't use would go unnoticed.
        for (fact, found) in names where !found.isEmpty && fact != .numericColumns && !takes.contains(fact)
            && !(fact == .columns && takes.contains(.numericColumns)) {
            return .refusal("\(description.title) can’t be limited to \(found.joined(separator: ", ")).")
        }
        if let unused = text.leftover {
            return .refusal("I couldn’t use “\(unused)” in that request. Names must match the dataset’s.")
        }
        return .requests([AnalysisRequest(capability: id, options: kept.merging(options) { $1 },
                                          steps: steps.isEmpty ? previous?.steps ?? [] : steps)])
    }

    /// Why the analysis can't do what the words ask, or `nil` if it may.
    private func problem(_ capability: AnyCapability, _ options: [String: JSONValue],
                         _ words: RequestWords) -> String? {
        // The service explains why a capability for another kind of dataset can't be used.
        guard capability.description.accepts == dataset.profile.kind else { return nil }
        if let problem = capability.type.problem(with: options, in: words) { return problem }
        guard dataset.profile.kind == .genotypes else { return nil }
        let title = capability.description.title, support = capability.type.plotSupport
        if !support.contains(.count), words.contains(RequestTerms.byCount) {
            return "\(title) can’t be plotted against N. Diversity can, such as “He ~ N”."
        }
        if words.contains(#"\bbox(?:es)?\b|\bbox ?-?plots?\b|\bridge"#) {
            return "The spread of values in each group is drawn as violins, or as boxes for more than "
                + "\(ViolinPlot.violinLimit) groups. Ask for a plot by population, for example."
        }
        if !support.contains(.position), words.contains(RequestTerms.position + "|" + RequestTerms.byContig) {
            return "\(title) can’t be plotted by position or contig. Diversity and per-locus differentiation can."
        }
        return !support.contains(.spread) && words.contains(RequestTerms.spread)
            ? "\(title) can’t be drawn as a density. Diversity and per-locus differentiation can." : nil
    }

    /// A choice as the user would write it.
    private static func words(_ choice: JSONValue) -> String {
        if case .string(let text) = choice { text } else { "" }
    }

    /// What a map's circles can show, in the user's words.
    private var mapSizes: [String] {
        let names = dataset.profile.names
        return dataset.profile.kind == .genotypes
            ? ["sample size", "He", "Ho", "A", "Ae", "Fis"] + (names[.populationNumbers] ?? [])
            : names[.nodeNumbers] ?? []
    }

    /// Why a map can't be drawn as asked, or `nil` if it may be.
    private func unusableMap(_ text: RequestWords) -> String? {
        if text.contains(#"\bcolou?r"#) { return "Circles can vary in size, but not in color yet." }
        if text.contains(#"\bmap\w*\s+(?:(?:of|the|my|all|each|every)\s+)*individuals?\b"#) {
            return "Maps show populations at their mean coordinates, not each individual."
        }
        return nil
    }

    /// Another dataset the words name, or the only one of the same kind in the file or else the library.
    private func takeOther(from text: inout RequestWords) -> OtherDataset? {
        let alike = others.filter { $0.kind == dataset.profile.kind }
        let named = text.takeNames(alike.map(\.name))
        if let other = alike.first(where: { $0.name == named.first }) { return other }
        let nearby = alike.filter(\.isNearby)
        return nearby.count == 1 ? nearby[0] : alike.count == 1 ? alike[0] : nil
    }

    /// The strata level in words such as "by Region". The innermost needs no naming, as it is the default.
    private func takeLevel(from text: inout RequestWords) -> [String] {
        for level in (dataset.profile.names[.strataLevels] ?? []).dropLast()
        where text.takeName(level, after: #"\b(?:by|among|between|within|across|at)\s+(?:the\s+|each\s+)?"#) {
            return [level]
        }
        return []
    }

    // MARK: - Choosing populations and loci

    /// What is wrong if the words have a condition that wasn't understood. Running without it would answer something
    /// else.
    private func unreadCondition(_ conditions: [RequestCondition], _ names: [DatasetFact: [String]],
                                 in text: RequestWords) -> String? {
        let own = dataset.profile.names
        let groupings = Set(own[.populationGroupings] ?? []).subtracting(own[.strataLevels] ?? [])
        if let fact = (own[.populationNumbers] ?? []).first(where: text.mentions) {
            return "“\(fact)” can be used to choose populations, such as “where \(fact) > 100”, "
                + "or to size a map’s circles, and only in those ways so far."
        }
        if let grouping = groupings.sorted().first(where: text.mentions) {
            return "“\(grouping)” can be used to choose populations, such as “where \(grouping) is …” and one of its "
                + "names, and only that way so far."
        }
        guard conditions.isEmpty, (names[.populations] ?? []).isEmpty, (names[.loci] ?? []).isEmpty,
              let words = text.firstMatch(
                  #"(?<=\w\s)(?:where|whose)\s+(?!is\b|are\b|was\b|were\b|do|did\b)[\w.-]+"#) else { return nil }
        let quantities = ["latitude", "longitude", "individuals"] + (own[.populationNumbers] ?? [])
            + (own[.populationGroupings] ?? [])
        return dataset.profile.kind == .genotypes
            ? "I couldn’t read the condition “\(words)…”. Conditions can be on \(quantities.joined(separator: ", ")). "
                + "Decorate the genotypes to add others. For loci, they can be on MAF, Ae, He, Ho, Fis, theta, "
                + "Phi_ST, Gst, G'st or Dest."
            : "Conditions such as “\(words)…” only work on genotypes."
    }

    /// The steps that take the part of the dataset an analysis is to be about.
    ///
    /// - Parameters:
    ///   - names: The names in the words; those the steps use are removed.
    ///   - capability: The analysis, which may take loci itself.
    /// - Returns: The steps, or why the words don't give them.
    private func limits(_ conditions: [RequestCondition], _ names: inout [DatasetFact: [String]],
                        on capability: String?, in text: RequestWords)
                            -> Result<[AnalysisRequest], RequestWords.Problem> {
        func problem(_ message: String) -> Result<[AnalysisRequest], RequestWords.Problem> {
            .failure(RequestWords.Problem(message: message))
        }
        var text = text
        // "Without permutations" removes no populations.
        while text.take(#"\b(?:no|without|skip\w*|omit\w*|ignor\w*)\s+"#
            + #"(?:any\s+|the\s+|all\s+)?(?:perm|test|signif)\w*"#) != nil {}
        let removes = text.contains(RequestTerms.exclusion)
        let takesLoci = capability.flatMap { catalog[id: $0]?.description }?.parameters.contains {
            if case .names(.loci) = $0.values { true } else { false }
        } ?? false
        let populations = names[.populations] ?? []
        let loci = removes || !takesLoci ? names[.loci] ?? [] : []
        guard !conditions.isEmpty || !populations.isEmpty || !loci.isEmpty else { return .success([]) }
        if text.hasNameRange { return problem("Ranges of names aren’t understood. List each name.") }
        if text.contains(#"\bnot\b|n't\b"#) { return problem("Say which to use or to leave out, without “not”.") }
        let steps = steps(conditions, populations: populations, loci: loci, removes: removes)
        if removes, steps.count > 1 || !populations.isEmpty && !(names[.loci] ?? []).isEmpty
            || !conditions.isEmpty && !(names[.loci] ?? []).isEmpty {
            return problem("Leave out one thing at a time: populations by one condition or by name, or loci.")
        }
        if steps.count > 1, text.contains(#"\bor\b"#) { return problem("Conditions combine with “and” only.") }
        names[.populations] = []
        if !loci.isEmpty { names[.loci] = [] }
        return .success(steps)
    }

    /// The steps that leave only the data a request is about.
    private func steps(_ conditions: [RequestCondition], populations: [String], loci: [String],
                       removes: Bool) -> [AnalysisRequest] {
        var steps = conditions.map { $0.request(removes: removes) }
        for (id, option, chosen) in [("select_populations", "populations", populations), ("select_loci", "loci", loci)]
        where !chosen.isEmpty {
            steps.append(AnalysisRequest(capability: id, options: [
                "action": .string(removes ? "remove" : "keep"), option: .array(chosen.map(JSONValue.string)),
            ]))
        }
        return steps
    }

    /// A request that makes a smaller dataset, or why the words don't give one.
    ///
    /// - Returns: `nil` if the words don't choose populations or loci.
    private func selection(_ conditions: [RequestCondition], _ names: [DatasetFact: [String]], among found: [String],
                           in text: RequestWords) -> RequestReading? {
        let populations = names[.populations] ?? [], loci = names[.loci] ?? []
        let removes = text.contains(RequestTerms.exclusion)
        let isChoosing = removes || text.contains(Self.selectionTerms)
        guard !conditions.isEmpty || !populations.isEmpty || isChoosing else { return nil }
        if text.hasNameRange { return .refusal("Ranges of names aren’t understood. List each name.") }
        if let unused = text.leftover {
            return .refusal("I couldn’t use “\(unused)” in that request. Names must match the dataset’s.")
        }
        if text.contains(#"\bnot\b|n't\b"#) { return .refusal("Say which to keep or to remove, without “not”.") }
        let requests = steps(conditions, populations: populations, loci: loci, removes: removes)
        if requests.count > 1, removes || text.contains(#"\bor\b"#) {
            return .refusal("Conditions combine with “and” only, and only to keep. Apply one at a time.")
        }
        guard var last = requests.last, isChoosing || !conditions.isEmpty else {
            return .refusal("Say which populations or loci, such as “keep populations where latitude > 33”, "
                + "“at least 10 "
                            + "individuals” or their names.")
        }
        // One new notebook, however many conditions it takes.
        last.steps = requests.dropLast()
        return .requests([last])
    }
}
