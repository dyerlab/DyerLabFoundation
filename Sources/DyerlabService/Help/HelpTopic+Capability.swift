//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic+Capability.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

extension HelpTopic {

    /// Writes the topic on an analysis from its description, with what has been written about it by hand.
    ///
    /// - Parameters:
    ///   - description: The analysis.
    ///   - topics: The ids of the topics on its options' values, by value.
    ///   - titles: The titles of the analyses, by id. Descriptions name them by id, which is for models.
    init(_ description: CapabilityDescription, topics: [String: String], titles: [String: String]) {
        func named(_ text: String) -> String {
            text.replacing(/[a-z]+(?:_[a-z]+)+/) { match in
                titles[String(match.output)].map { "“\($0)”" } ?? String(match.output)
            }
        }
        var passages = Self.guidance[description.id] ?? []
        if let isNotFor = description.isNotFor { passages.append(Passage("What it isn’t for", named(isNotFor))) }
        let needs = description.requirements.map { ($0.minimum > 1 ? "at least \($0.minimum) " : "") + $0.fact.title }
            .joined(separator: " and ")
        passages.append(Passage("What it needs", "A \(description.accepts.rawValue) dataset"
                                + (needs.isEmpty ? "." : " with \(needs).")))
        if let kind = description.makes {
            passages.append(Passage("What it makes", "A new \(kind.rawValue) dataset. The one it starts from "
                                    + "doesn’t change."))
        }
        self.init(id: description.id, title: description.title, synonyms: description.synonyms,
                  summary: named(description.summary), passages: passages,
                  options: description.parameters.map { HelpOption($0, topics: topics) },
                  examples: [description.example] + (Self.furtherExamples[description.id] ?? []))
    }

    /// When to use an analysis and what it assumes, by capability id.
    private static let guidance: [String: [Passage]] = [
        "genetic_structure": [
            Passage("Choosing a statistic", "Φ_ST is the default, overall and by locus. Use θ to compare with "
                    + "published Fst. At loci with many alleles, use G′st or Dest instead of Gst, which can’t get "
                    + "large there however different the populations are."),
            Passage("What it assumes", "The populations were chosen before looking at the genotypes, individuals were "
                    + "sampled at random within them, and the loci are codominant and independent of one another."),
            Passage("When θ is 1 at some loci", "They have fixed differences: no population has more than one allele, and they "
                    + "don’t all have the same one. A map of them can show where populations have been separated. Otherwise "
                    + "they say little, and “filter loci where theta < 1” makes a dataset without them."),
            Passage("When θ is 0.5 at many loci", "It usually comes from small samples. If one adult is genotyped in a "
                    + "population and it is the only heterozygote, θ is 0.5 with many populations and 0.56 with five. "
                    + "“Filter populations where N > 4” makes a dataset without the small samples."),
        ],
        "outlier_loci": [
            Passage("What it finds", "Suggestions. A locus under selection for different alleles in different places, or "
                    + "close to one, has a higher Fst than the rest. So can a neutral locus, by chance or because of "
                    + "the populations’ history. Look for other evidence before calling it selection."),
            Passage("The two methods", "The chi-square method learns how much neutral loci vary from the loci themselves, "
                    + "leaving out the highest and lowest 5%. It needs at least 100 loci and finds only high Fst. The "
                    + "island model simulates neutral loci with the same Fst and sample sizes. It works with fewer loci "
                    + "and finds low Fst too, but takes every pair of populations to be equally related. With thousands "
                    + "of loci, finding low Fst takes more simulations, such as 2,000,000."),
            Passage("When populations are related unequally", "Populations along a coast, or from two regions, make "
                    + "neutral loci vary more than the island model expects, so it suggests too many. In simulated "
                    + "populations that exchange migrants only with their neighbors, it suggested about 26 of 1,770 "
                    + "neutral loci, and the chi-square method about 2. A note says when the data look like this."),
            Passage("Which loci are tested", "Those with two alleles, an expected heterozygosity of at least 0.1, and 5 or "
                    + "more adults genotyped in at least 90% of the populations. Each limit can be changed, as in “find "
                    + "outlier loci with 75% of populations genotyped”."),
            Passage("The Fst it uses", "It is the variance in allele frequency among populations over p(1 − p), not corrected "
                    + "for sample size, so it is higher than θ. It is for comparing loci with one another."),
        ],
        "filter_loci": [
            Passage("Keep or remove", "“Filter loci by MAF > 0.05” keeps the loci that meet the condition, as in R. “Remove "
                    + "loci where theta is between 0.499 and 0.501” takes them out."),
            Passage("MAF or Ae", "MAF is the usual filter, and with two alleles Ae says the same: a MAF of 0.01 is an Ae of "
                    + "1.020, 0.05 is 1.105 and 0.1 is 1.220. With more alleles, MAF looks only at the second most common, "
                    + "and Ae at all of them, so Ae is the better filter there."),
            Passage("What it makes", "A new notebook in a file of its own. The one you started from doesn’t change."),
            Passage("Filtering before looking for outliers", "Removing loci by θ removes the evidence that outliers are "
                    + "found from, so filter by MAF or sample size for that instead."),
        ],
    ]

    /// Requests to try besides an analysis's own example, by capability id.
    private static let furtherExamples: [String: [String]] = [
        "genetic_diversity": ["Plot Fis ~ Ho", "Plot Fis ~ Ho by population",
                              "Plot the distribution of Fis across populations"],
        "genetic_structure": ["Estimate theta", "Plot the density of G'st", "Phi_ST by locus"],
        "outlier_loci": ["Outlier loci with OutFLANK", "Outlier loci by position"],
        "filter_loci": ["Remove loci where theta is between 0.499 and 0.501", "Filter loci by Ae > 1.105", "Plot MAF by locus"],
    ]
}

extension CapabilityDescription {

    /// Whether one of the options can be a value.
    func offers(_ value: String) -> Bool {
        parameters.contains { parameter in
            switch parameter.values {
            case .choice(let choices), .choiceOrName(let choices, _): choices.contains { $0.value == value }
            default: false
            }
        }
    }
}
