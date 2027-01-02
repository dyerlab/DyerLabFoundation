//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticStructureCapability+Help.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension GeneticStructureCapability {

    /// When to use it and what it assumes.
    static let guidance = """
        ## Choosing a statistic
        Φ_ST is the default, overall and by locus: an AMOVA with one level, individuals in populations, from
        Smouse & Peakall’s distances between genotypes. θ comes from an AMOVA with a level for individuals
        within populations as well, so it also gives F_IS and F_IT, and it is what published work usually means
        by Fst. Φ_ST is the larger of the two, so don’t compare one with the other. At loci with many alleles,
        use G′st or Dest instead of Gst, which can’t get large there however different the populations are.

        ## A place to start
        “Plot the distribution of theta across loci” shows what the loci are like. “Filter loci where theta <
        1”, or by MAF or Ae, makes a dataset of those you need. “Are the populations different?” then estimates
        Φ_ST over all of them and tests it.

        ## What it assumes
        The populations were chosen before looking at the genotypes, individuals were sampled at random within
        them, and the loci are codominant and independent of one another.

        ## When θ is 1 at some loci
        They have fixed differences: no population has more than one allele, and they don’t all have the same
        one. A map of them can show where populations have been separated. Otherwise they say little, and
        “filter loci where theta < 1” makes a dataset without them.

        ## When θ is 0.5 at many loci
        It usually comes from small samples. If one adult is genotyped in a population and it is the only
        heterozygote, θ is 0.5 with many populations and 0.56 with five. “Filter populations where N > 4” makes
        a dataset without the small samples.
        """

    /// Its statistics. Each id is `statistic.` and the value an option has for it.
    static let explains = [
        HelpTopic(
            id: "statistic.phi_st_genotypes", title: "Φ_ST",
            synonyms: ["Φ_ST", "PhiST", "Phi", "Phi_ST", "Smouse & Peakall", "one-level AMOVA"],
            summary: "The share of the genetic variance that is among populations, from an analysis of "
                + "molecular variance (AMOVA) of individuals, with Smouse & Peakall’s (1999) distances "
                + "between genotypes.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                0 means the populations have the same allele frequencies, and 1 that each is fixed for its own
                allele. An estimate can fall a little below 0, which means no differentiation was found.

                ## The test
                The permutation test shuffles the individuals among populations. P is how often that gives a
                value at least as large as the one observed.

                ## Why it is larger than θ
                A genotype is two alleles from the same population. What the population gives them adds up, and the
                chance differences between them partly cancel, so whole genotypes differ more clearly among
                populations than single alleles do. With random mating Φ_ST is about 2θ / (1 + θ): where θ is 0.10,
                it is about 0.18. Extra homozygotes (F_IS above 0) lower it and extra heterozygotes raise it.
                Compare it with other values of Φ_ST, not with published Fst.
                """),
            examples: ["Estimate Phi_ST", "Phi_ST by locus", "Run an AMOVA with 9999 permutations"],
            related: ["statistic.theta", "statistic.phi_st_gene_copies"],
            values: ["phi_st"]),
        HelpTopic(
            id: "statistic.theta", title: "θ, Weir & Cockerham’s Fst",
            synonyms: ["θ", "theta", "Fst", "F_ST", "Weir & Cockerham", "Weir and Cockerham"],
            summary: "Weir & Cockerham’s (1984) estimator of Wright’s Fst: the correlation between alleles "
                + "drawn from the same population, relative to all of them.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It allows for the number of populations and for unequal samples. It is the usual meaning of
                “Fst” in published work, so use it for comparisons.

                ## The AMOVA it comes from
                Its analysis of variance has a level for individuals within populations as well as one for
                populations. What is left within individuals is separate, so inbreeding doesn’t change θ, and
                the table also gives F_IS and F_IT.
                """),
            examples: ["Estimate theta", "Fst by locus", "Run an AMOVA with individuals within populations"],
            related: ["statistic.phi_st_genotypes", "statistic.f_is"]),
        HelpTopic(
            id: "statistic.phi_st_gene_copies", title: "Φ_ST from gene copies",
            synonyms: ["Φ_ST gene copies", "haplotypic Phi_ST"],
            summary: "Φ_ST from an AMOVA of gene copies, two for each individual (Excoffier et al. 1992). It "
                + "is close to θ, without a level for individuals.",
            passages: HelpTopic.Passage.list("""
                ## When the permuted values don’t center on 0
                This AMOVA takes the two gene copies in each individual to be independent, but the permutations
                keep them together. Extra homozygotes among all the individuals (F_IT above 0) move the permuted
                values above 0, and extra heterozygotes below it, by about F_IT / 2n for n individuals in each
                population. More loci make the values narrower but don’t change the shift. P is still sound.
                """),
            examples: ["Phi_ST from gene copies"],
            related: ["statistic.phi_st_genotypes", "statistic.theta", "statistic.f_it"]),
        HelpTopic(
            id: "statistic.gst_prime", title: "G′st, Hedrick’s standardized Gst",
            synonyms: ["G′st", "Gst prime", "Hedrick’s Gst", "Hedrick’s G′st"],
            summary: "Gst divided by the largest value it could have at that level of diversity (Hedrick "
                + "2005), so that 1 is always possible.",
            passages: HelpTopic.Passage.list("""
                ## When to use it
                At loci with many alleles, such as microsatellites, where Gst is held down by diversity within
                populations.
                """),
            examples: ["Estimate G'st by locus", "Plot the density of G'st"]),
        HelpTopic(
            id: "statistic.dest", title: "Dest, Jost’s D",
            synonyms: ["Dest", "Jost’s D", "D", "Djost"],
            summary: "How far populations differ in the alleles they hold (Jost 2008): 0 when they have the "
                + "same frequencies, 1 when they share no alleles.",
            passages: HelpTopic.Passage.list("""
                ## When to use it
                At loci with many alleles. At loci with few alleles or little diversity it is unreliable, and
                results there carry a warning.
                """),
            examples: ["Estimate Dest by locus"]),
        HelpTopic(
            id: "statistic.gst", title: "Gst",
            synonyms: ["Nei’s Gst", "Nei Gst"],
            summary: "The share of expected heterozygosity that is among populations (Nei 1973): Gst = 1 − Hs "
                + "/ Ht.",
            passages: HelpTopic.Passage.list("""
                ## When not to use it
                It can’t exceed 1 − Hs, so at a locus with many alleles it is small even when populations share
                none. Use G′st or Dest there; results at such loci carry a warning.
                """),
            examples: ["Estimate Gst by locus"],
            related: ["statistic.gst_prime", "statistic.dest"]),
        HelpTopic(
            id: "statistic.f_is", title: "F_IS, inbreeding within populations",
            synonyms: ["F_IS", "Fis", "inbreeding coefficient"],
            summary: "How far observed heterozygosity falls short of what random mating within populations "
                + "would give.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                Above 0, there are too few heterozygotes, from inbreeding, null alleles or hidden subdivision.
                Below 0, there are too many.

                ## Two ways to estimate it
                Genetic structure gives Weir & Cockerham’s (1984) value over all populations together. Genetic
                diversity gives 1 − Ho / He, for each population if asked.
                """),
            examples: ["Fis by population"],
            values: ["Fis"]),
        HelpTopic(
            id: "statistic.f_it", title: "F_IT, inbreeding overall",
            synonyms: ["F_IT", "Fit"],
            summary: "How far observed heterozygosity falls short of what random mating among all the "
                + "individuals would give (Weir & Cockerham 1984).",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It combines inbreeding within populations, F_IS, with differentiation among them, θ.
                """),
            examples: ["Estimate F_IT"],
            related: ["statistic.f_is", "statistic.theta"]),
    ]
}
