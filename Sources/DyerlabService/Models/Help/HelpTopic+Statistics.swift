//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpTopic+Statistics.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

extension HelpTopic {

    /// What the statistics are. Each id is `statistic.` and the value an option has for it.
    static let statistics = [
        HelpTopic(
            id: "statistic.Ae", title: "Ae, the effective number of alleles",
            synonyms: ["Ae", "effective number of alleles", "effective alleles", "effective allele number"],
            summary: "The number of equally common alleles that would give the diversity seen: Ae = 1 / Σp², where p "
                + "are the frequencies of the alleles at a locus.",
            passages: [
                Passage("Reading it", "It runs from 1, when there is one allele, to the number of alleles, when all "
                        + "are equally common. Rare alleles add little to it, so it depends less on sample size than "
                        + "the number of alleles does."),
                Passage("As a filter", "It does what a MAF filter does, using every allele: with two alleles, a MAF "
                        + "of 0.05 is an Ae of 1.105."),
                Passage("Not to be confused", "Ae isn’t Ne, the effective population size."),
            ],
            examples: ["Estimate Ae", "Ae by population", "Plot Ae against latitude"]),
        HelpTopic(
            id: "statistic.MAF", title: "MAF, the minor allele frequency",
            synonyms: ["MAF", "minor allele frequency", "minor allele"],
            summary: "The frequency of the second most common allele at a locus, from all adults.",
            passages: [
                Passage("Reading it", "It runs from 0, when there is one allele, to 0.5. A rare allele says "
                        + "little about populations, and one adult can decide what it says, so loci with a MAF under "
                        + "0.05 or 0.01 are often left out first."),
                Passage("Ae instead", "With two alleles, Ae = 1 / (MAF² + (1 − MAF)²), so a MAF of 0.01 is an Ae "
                        + "of 1.020, 0.05 is 1.105 and 0.1 is 1.220. With more alleles, MAF ignores all but two of "
                        + "them and Ae uses them all, so filter by Ae."),
            ],
            examples: ["Plot MAF by locus", "Filter loci by MAF > 0.05", "MAF ~ Ae"], related: ["statistic.Ae"]),
        HelpTopic(
            id: "statistic.phi_st", title: "Φ_ST", synonyms: ["Φ_ST", "PhiST", "Phi", "Phi_ST"],
            summary: "The share of all the genetic variance that is among populations, from an analysis of molecular "
                + "variance (AMOVA) of gene copies.",
            passages: [
                Passage("Reading it", "0 means the populations have the same allele frequencies, and 1 that each is "
                        + "fixed for its own allele. An estimate can fall a little below 0, which means no "
                        + "differentiation was found."),
                Passage("The test", "The permutation test shuffles the data among populations. P is how often that "
                        + "gives a value at least as large as the one observed."),
                Passage("When the permuted values don’t center on 0",
                        "This AMOVA has no level for individuals: it takes "
                        + "the two gene copies in each to be independent, but the permutations keep them together. "
                        + "Extra homozygotes among all the individuals (F_IT above 0) move the permuted values "
                        + "above 0, and extra heterozygotes below it, by about F_IT / 2n for n individuals in each "
                        + "population. More loci make the values narrower but don’t change the shift. P is still "
                        + "sound. θ has a level for individuals, so its permuted values center on 0."),
            ],
            examples: ["Estimate Phi_ST", "Phi_ST by locus", "Run an AMOVA with 9999 permutations"],
            related: ["statistic.theta", "statistic.f_is", "statistic.f_it"]),
        HelpTopic(
            id: "statistic.theta", title: "θ, Weir & Cockerham’s Fst",
            synonyms: ["θ", "theta", "Fst", "F_ST", "Weir & Cockerham", "Weir and Cockerham"],
            summary: "Weir & Cockerham’s (1984) estimator of Wright’s Fst: the correlation between alleles drawn from "
                + "the same population, relative to all of them.",
            passages: [Passage("Reading it", "It allows for the number of populations and for unequal samples. It is "
                               + "the usual meaning of “Fst” in published work, so use it for comparisons.")],
            examples: ["Estimate theta", "Fst by locus"]),
        HelpTopic(
            id: "statistic.phi_st_genotypes", title: "Φ_ST from genotypes",
            synonyms: ["Φ_ST genotypes", "genotypic Phi_ST", "Smouse & Peakall"],
            summary: "Φ_ST with whole individuals as the unit in place of gene copies, from Smouse & Peakall’s "
                + "distance between genotypes.",
            passages: [Passage("Reading it", "Within-population variance here includes the difference between an "
                               + "individual’s two alleles, so it needn’t equal Φ_ST from gene copies.")]),
        HelpTopic(
            id: "statistic.gst_prime", title: "G′st, Hedrick’s standardized Gst",
            synonyms: ["G′st", "Gst prime", "Hedrick’s Gst", "Hedrick’s G′st"],
            summary: "Gst divided by the largest value it could have at that level of diversity (Hedrick 2005), so "
                + "that 1 is always possible.",
            passages: [Passage("When to use it", "At loci with many alleles, such as microsatellites, where Gst is "
                               + "held down by diversity within populations.")],
            examples: ["Estimate G'st by locus", "Plot the density of G'st"]),
        HelpTopic(
            id: "statistic.dest", title: "Dest, Jost’s D", synonyms: ["Dest", "Jost’s D", "D", "Djost"],
            summary: "How far populations differ in the alleles they hold (Jost 2008): 0 when they have the same "
                + "frequencies, 1 when they share no alleles.",
            passages: [Passage("When to use it", "At loci with many alleles. At loci with few alleles or little "
                               + "diversity it is unreliable, and results there carry a warning.")],
            examples: ["Estimate Dest by locus"]),
        HelpTopic(
            id: "statistic.gst", title: "Gst", synonyms: ["Nei’s Gst", "Nei Gst"],
            summary: "The share of expected heterozygosity that is among populations (Nei 1973): Gst = 1 − Hs / Ht.",
            passages: [Passage("When not to use it", "It can’t exceed 1 − Hs, so at a locus with many alleles it is "
                               + "small even when populations share none. Use G′st or Dest there; results at such loci "
                               + "carry a warning.")],
            examples: ["Estimate Gst by locus"], related: ["statistic.gst_prime", "statistic.dest"]),
        HelpTopic(
            id: "statistic.f_is", title: "F_IS, inbreeding within populations",
            synonyms: ["F_IS", "Fis", "inbreeding coefficient"],
            summary: "How far observed heterozygosity falls short of what random mating within populations would give.",
            passages: [
                Passage("Reading it", "Above 0, there are too few heterozygotes, from inbreeding, null alleles or "
                        + "hidden subdivision. Below 0, there are too many."),
                Passage("Two ways to estimate it", "Genetic structure gives Weir & Cockerham’s (1984) value over all "
                        + "populations together. Genetic diversity gives 1 − Ho / He, for each population if asked."),
            ],
            examples: ["Fis by population"], related: ["genetic_diversity"]),
        HelpTopic(
            id: "statistic.f_it", title: "F_IT, inbreeding overall", synonyms: ["F_IT", "Fit"],
            summary: "How far observed heterozygosity falls short of what random mating among all the individuals "
                + "would give (Weir & Cockerham 1984).",
            passages: [Passage("Reading it", "It combines inbreeding within populations, F_IS, with differentiation "
                               + "among them, θ.")],
            related: ["statistic.f_is", "statistic.theta"]),
    ]
}
